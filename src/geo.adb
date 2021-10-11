with Ada.Numerics.Long_Elementary_Functions;
package body Geo is
   use Ada.Numerics.Long_Elementary_Functions;
   Eps : constant Long_Float := 1.0E-10;

   function Cross (Ax, Ay, Bx, By : Long_Float) return Long_Float is
   begin
      return Ax * By - Ay * Bx;
   end Cross;

   function Between (X, A, B : Long_Float) return Boolean is
   begin
      return X >= Long_Float'Min (A, B) - Eps and then X <= Long_Float'Max (A, B) + Eps;
   end Between;

   function On_Edge (Z : Zone; Lat, Lon : Long_Float) return Boolean is
      A, B : Vertex;
      C : Long_Float;
   begin
      for I in 1 .. Z.Count loop
         A := Z.Verts (I);
         if I = Z.Count then B := Z.Verts (1); else B := Z.Verts (I + 1); end if;
         C := Cross (Lat - A.Lat, Lon - A.Lon, B.Lat - A.Lat, B.Lon - A.Lon);
         if abs C <= Eps and then Between (Lat, A.Lat, B.Lat) and then Between (Lon, A.Lon, B.Lon) then
            return True;
         end if;
      end loop;
      return False;
   end On_Edge;

   function Inside (Z : Zone; Lat, Lon, Alt : Long_Float) return Boolean is
      J : Natural;
      Flip : Boolean := False;
      A, B : Vertex;
   begin
      if Z.Count < 3 then return False; end if;
      if Alt < Z.Min_Alt - Eps or else Alt > Z.Max_Alt + Eps then return False; end if;
      if On_Edge (Z, Lat, Lon) then return True; end if;
      J := Z.Count;
      for I in 1 .. Z.Count loop
         A := Z.Verts (I);
         B := Z.Verts (J);
         if ((A.Lat > Lat) /= (B.Lat > Lat)) and then
            (Lon < (B.Lon - A.Lon) * (Lat - A.Lat) / (B.Lat - A.Lat) + A.Lon)
         then
            Flip := not Flip;
         end if;
         J := I;
      end loop;
      return Flip;
   end Inside;

   procedure Segment_Intervals
     (Z : Zone; Lat1, Lon1, Alt1, Lat2, Lon2, Alt2 : Long_Float;
      N : out Natural; Out_Intervals : out Interval_Array)
   is
      type T_Array is array (1 .. Max_Intervals) of Long_Float;
      T_Arr : T_Array;
      TC : Natural := 0;
      R_Lat, R_Lon, S_Lat, S_Lon, Den, AP_Lat, AP_Lon, T, U, RR, Bound_Alt : Long_Float;
      A, B : Vertex;
      Key, TA, TB, TM, M_Lat, M_Lon, M_Alt : Long_Float;
      J : Integer;

      procedure Add_T (V : Long_Float) is
      begin
         if V < -Eps or else V > 1.0 + Eps then return; end if;
         if TC < T_Arr'Last then
            TC := TC + 1;
            if V < 0.0 then T_Arr (TC) := 0.0;
            elsif V > 1.0 then T_Arr (TC) := 1.0;
            else T_Arr (TC) := V;
            end if;
         end if;
      end Add_T;
   begin
      N := 0;
      if Z.Count < 3 then return; end if;
      Add_T (0.0);
      Add_T (1.0);
      R_Lat := Lat2 - Lat1;
      R_Lon := Lon2 - Lon1;
      for I in 1 .. Z.Count loop
         A := Z.Verts (I);
         if I = Z.Count then B := Z.Verts (1); else B := Z.Verts (I + 1); end if;
         S_Lat := B.Lat - A.Lat;
         S_Lon := B.Lon - A.Lon;
         Den := Cross (R_Lat, R_Lon, S_Lat, S_Lon);
         AP_Lat := A.Lat - Lat1;
         AP_Lon := A.Lon - Lon1;
         if abs Den > Eps then
            T := Cross (AP_Lat, AP_Lon, S_Lat, S_Lon) / Den;
            U := Cross (AP_Lat, AP_Lon, R_Lat, R_Lon) / Den;
            if T >= -Eps and then T <= 1.0 + Eps and then U >= -Eps and then U <= 1.0 + Eps then
               Add_T (T);
            end if;
         else
            if abs Cross (AP_Lat, AP_Lon, R_Lat, R_Lon) <= Eps then
               RR := R_Lat * R_Lat + R_Lon * R_Lon;
               if RR > Eps then
                  Add_T ((AP_Lat * R_Lat + AP_Lon * R_Lon) / RR);
                  Add_T (((B.Lat - Lat1) * R_Lat + (B.Lon - Lon1) * R_Lon) / RR);
               end if;
            end if;
         end if;
      end loop;
      if abs (Alt2 - Alt1) > Eps then
         for Bound in 1 .. 2 loop
            if Bound = 1 then Bound_Alt := Z.Min_Alt; else Bound_Alt := Z.Max_Alt; end if;
            T := (Bound_Alt - Alt1) / (Alt2 - Alt1);
            if T > Eps and then T < 1.0 - Eps then Add_T (T); end if;
         end loop;
      end if;
      for I in 2 .. TC loop
         Key := T_Arr (I);
         J := I - 1;
         while J >= 1 and then T_Arr (J) > Key loop
            T_Arr (J + 1) := T_Arr (J);
            J := J - 1;
         end loop;
         T_Arr (J + 1) := Key;
      end loop;
      for I in 1 .. TC - 1 loop
         TA := T_Arr (I);
         TB := T_Arr (I + 1);
         if TB - TA > Eps then
            TM := (TA + TB) / 2.0;
            M_Lat := Lat1 + TM * R_Lat;
            M_Lon := Lon1 + TM * R_Lon;
            M_Alt := Alt1 + TM * (Alt2 - Alt1);
            if Inside (Z, M_Lat, M_Lon, M_Alt) then
               if N > 0 and then abs (Out_Intervals (N).B - TA) <= 1.0E-9 then
                  Out_Intervals (N).B := TB;
               elsif N < Max_Intervals then
                  N := N + 1;
                  Out_Intervals (N) := (A => TA, B => TB);
               end if;
            end if;
         end if;
      end loop;
   end Segment_Intervals;
end Geo;
