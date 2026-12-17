with Ada.Text_IO; use Ada.Text_IO;
with Ada.Command_Line; use Ada.Command_Line;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Ada.Long_Float_Text_IO;
with Ada.Strings;
with Ada.Strings.Fixed;
with Ada.Containers.Vectors;
with Geo;

procedure Dronefence is
   Bad_Input : exception;
   type Point is record
      T : Integer;
      Lat, Lon, Alt : Long_Float;
   end record;
   package Point_Vectors is new Ada.Containers.Vectors (Positive, Point);
   type Zone_Info is record
      Id : Unbounded_String;
      Shape : Geo.Zone;
   end record;
   package Zone_Vectors is new Ada.Containers.Vectors (Positive, Zone_Info);
   type Episode is record
      Start_T, End_T : Long_Float;
      Start_Lat, Start_Lon, Start_Alt : Long_Float;
      End_Lat, End_Lon, End_Alt : Long_Float;
      Max_Alt : Long_Float;
   end record;
   package Episode_Vectors is new Ada.Containers.Vectors (Positive, Episode);

   Flight_Path, Fence_Path, Report_Path : Unbounded_String;
   Dwell_S, Release_S : Long_Float := 5.0;
   Idx : Positive := 1;

   function Fmt (V : Long_Float; Aft : Natural) return String is
      Buf : String (1 .. 64) := (others => ' ');
   begin
      Ada.Long_Float_Text_IO.Put (Buf, V, Fore => 1, Aft => Aft, Exp => 0);
      return Ada.Strings.Fixed.Trim (Buf, Ada.Strings.Both);
   end Fmt;

   function Int_Img (V : Integer) return String is
   begin
      return Ada.Strings.Fixed.Trim (Integer'Image (V), Ada.Strings.Both);
   end Int_Img;

   function To_Float (S, What : String) return Long_Float is
   begin
      if S = "" then raise Bad_Input with "missing " & What; end if;
      return Long_Float'Value (S);
   exception
      when Constraint_Error => raise Bad_Input with "invalid " & What & ": " & S;
   end To_Float;

   function To_Int (S, What : String) return Integer is
   begin
      if S = "" then raise Bad_Input with "missing " & What; end if;
      return Integer'Value (S);
   exception
      when Constraint_Error => raise Bad_Input with "invalid " & What & ": " & S;
   end To_Int;

   function Next_Token (Line : String; P : in out Natural) return String is
      First : Natural;
   begin
      while P <= Line'Last and then (Line (P) = ' ' or else Line (P) = ASCII.HT) loop
         P := P + 1;
      end loop;
      First := P;
      while P <= Line'Last and then Line (P) /= ' ' and then Line (P) /= ASCII.HT loop
         P := P + 1;
      end loop;
      if First > Line'Last then return ""; end if;
      return Line (First .. P - 1);
   end Next_Token;

   procedure Check_Coord (Lat, Lon : Long_Float) is
   begin
      if Lat < -90.0 or else Lat > 90.0 then raise Bad_Input with "latitude outside [-90, 90]"; end if;
      if Lon < -180.0 or else Lon > 180.0 then raise Bad_Input with "longitude outside [-180, 180]"; end if;
   end Check_Coord;

   procedure Read_Flight (Path : String; Pts : out Point_Vectors.Vector) is
      F : File_Type;
      Line : String (1 .. 512);
      Last, P, T : Natural;
      Lat, Lon, Alt : Long_Float;
   begin
      Pts.Clear;
      Open (F, In_File, Path);
      begin
         while not End_Of_File (F) loop
            Get_Line (F, Line, Last);
            if Last >= 1 and then Line (Last) = ASCII.CR then Last := Last - 1; end if;
            for J in Last + 1 .. Line'Last loop Line (J) := ' '; end loop;
            P := 1;
            declare
               S1 : constant String := Next_Token (Line, P);
            begin
               if S1'Length = 0 or else S1 (S1'First) = '#' then
                  null;
               else
                  T := Natural (To_Int (S1, "elapsed seconds"));
                  if T > 2_000_000_000 then raise Bad_Input with "sample time out of range"; end if;
                  Lat := To_Float (Next_Token (Line, P), "latitude");
                  Lon := To_Float (Next_Token (Line, P), "longitude");
                  Alt := To_Float (Next_Token (Line, P), "altitude");
                  Check_Coord (Lat, Lon);
                  if Next_Token (Line, P) /= "" then raise Bad_Input with "extra fields on flight line"; end if;
                  if not Pts.Is_Empty and then T <= Pts.Element (Pts.Last_Index).T then
                     raise Bad_Input with "sample times must strictly increase";
                  end if;
                  Pts.Append ((T => Integer (T), Lat => Lat, Lon => Lon, Alt => Alt));
               end if;
            end;
         end loop;
      exception
         when others => Close (F); raise;
      end;
      Close (F);
      if Pts.Length < 2 then raise Bad_Input with "flight log needs at least two samples"; end if;
   end Read_Flight;

   procedure Read_Fences (Path : String; Zones : out Zone_Vectors.Vector) is
      F : File_Type;
      Line : String (1 .. 512);
      Last, P : Natural;
      Have_Zone : Boolean := False;
      Cur : Geo.Zone;
      Cur_Id : Unbounded_String;
      Min_Alt, Max_Alt, Lat, Lon : Long_Float;
   begin
      Zones.Clear;
      Open (F, In_File, Path);
      begin
         while not End_Of_File (F) loop
            Get_Line (F, Line, Last);
            if Last >= 1 and then Line (Last) = ASCII.CR then Last := Last - 1; end if;
            for J in Last + 1 .. Line'Last loop Line (J) := ' '; end loop;
            P := 1;
            declare
               Tok : constant String := Next_Token (Line, P);
            begin
               if Tok'Length = 0 or else Tok (Tok'First) = '#' then
                  null;
               elsif Tok = "ZONE" then
                  if Have_Zone then Zones.Append ((Id => Cur_Id, Shape => Cur)); end if;
                  Cur_Id := To_Unbounded_String (Next_Token (Line, P));
                  if Length (Cur_Id) = 0 then raise Bad_Input with "ZONE needs an identifier"; end if;
                  Min_Alt := To_Float (Next_Token (Line, P), "zone minimum altitude");
                  Max_Alt := To_Float (Next_Token (Line, P), "zone maximum altitude");
                  if Max_Alt < Min_Alt then raise Bad_Input with "zone maximum altitude below minimum"; end if;
                  if Next_Token (Line, P) /= "" then raise Bad_Input with "extra fields on ZONE line"; end if;
                  Cur := (Min_Alt => Min_Alt, Max_Alt => Max_Alt, Count => 0,
                          Verts => (others => (Lat => 0.0, Lon => 0.0)));
                  Have_Zone := True;
               elsif Tok = "V" then
                  if not Have_Zone then raise Bad_Input with "vertex line before ZONE"; end if;
                  Lat := To_Float (Next_Token (Line, P), "vertex latitude");
                  Lon := To_Float (Next_Token (Line, P), "vertex longitude");
                  Check_Coord (Lat, Lon);
                  if Next_Token (Line, P) /= "" then raise Bad_Input with "extra fields on V line"; end if;
                  if Cur.Count >= Geo.Max_Vertices then raise Bad_Input with "too many vertices in zone"; end if;
                  Cur.Count := Cur.Count + 1;
                  Cur.Verts (Cur.Count) := (Lat => Lat, Lon => Lon);
               else
                  raise Bad_Input with "unknown fence token " & Tok;
               end if;
            end;
         end loop;
      exception
         when others => Close (F); raise;
      end;
      Close (F);
      if Have_Zone then Zones.Append ((Id => Cur_Id, Shape => Cur)); end if;
      if Zones.Is_Empty then raise Bad_Input with "fence file contains no zones"; end if;
      for I in 1 .. Natural (Zones.Length) loop
         if Zones.Element (I).Shape.Count < 3 then raise Bad_Input with "zone needs at least three vertices"; end if;
         for J in I + 1 .. Natural (Zones.Length) loop
            if To_String (Zones.Element (I).Id) = To_String (Zones.Element (J).Id) then
               raise Bad_Input with "duplicate zone id " & To_String (Zones.Element (I).Id);
            end if;
         end loop;
      end loop;
   end Read_Fences;

   procedure Build_Raw (Z : Geo.Zone; Pts : Point_Vectors.Vector; Raw : in out Episode_Vectors.Vector) is
      Cur : Episode;
      Has_Cur : Boolean := False;
      N : Natural;
      Ints : Geo.Interval_Array;

      procedure Flush is
      begin
         if Has_Cur then
            Raw.Append (Cur);
            Has_Cur := False;
         end if;
      end Flush;
   begin
      Raw.Clear;
      for I in 1 .. Natural (Pts.Length) - 1 loop
         declare
            P1 : constant Point := Pts.Element (I);
            P2 : constant Point := Pts.Element (I + 1);
            Dt : constant Long_Float := Long_Float (P2.T - P1.T);
         begin
            Geo.Segment_Intervals (Z, P1.Lat, P1.Lon, P1.Alt, P2.Lat, P2.Lon, P2.Alt, N, Ints);
            for K in 1 .. N loop
               declare
                  TA : constant Long_Float := Ints (K).A;
                  TB : constant Long_Float := Ints (K).B;
                  Tin : constant Long_Float := Long_Float (P1.T) + TA * Dt;
                  Tout : constant Long_Float := Long_Float (P1.T) + TB * Dt;
                  LatA : constant Long_Float := P1.Lat + TA * (P2.Lat - P1.Lat);
                  LonA : constant Long_Float := P1.Lon + TA * (P2.Lon - P1.Lon);
                  AltA : constant Long_Float := P1.Alt + TA * (P2.Alt - P1.Alt);
                  LatB : constant Long_Float := P1.Lat + TB * (P2.Lat - P1.Lat);
                  LonB : constant Long_Float := P1.Lon + TB * (P2.Lon - P1.Lon);
                  AltB : constant Long_Float := P1.Alt + TB * (P2.Alt - P1.Alt);
               begin
                  if Tout - Tin > 1.0E-9 then
                     if Has_Cur and then abs (Tin - Cur.End_T) <= 1.0E-7 then
                        Cur.End_T := Tout;
                        Cur.End_Lat := LatB;
                        Cur.End_Lon := LonB;
                        Cur.End_Alt := AltB;
                        if AltA > Cur.Max_Alt then Cur.Max_Alt := AltA; end if;
                        if AltB > Cur.Max_Alt then Cur.Max_Alt := AltB; end if;
                     else
                        Flush;
                        Cur := (Start_T => Tin, End_T => Tout, Start_Lat => LatA, Start_Lon => LonA,
                                Start_Alt => AltA, End_Lat => LatB, End_Lon => LonB, End_Alt => AltB,
                                Max_Alt => Long_Float'Max (AltA, AltB));
                        Has_Cur := True;
                     end if;
                  end if;
               end;
            end loop;
         end;
      end loop;
      Flush;
   end Build_Raw;

   function Process_Zone (Z : Geo.Zone; Pts : Point_Vectors.Vector; Dwell, Release : Long_Float)
     return Episode_Vectors.Vector
   is
      Raw, Merged, Confirmed : Episode_Vectors.Vector;
      Cur, E : Episode;
      Has : Boolean := False;
   begin
      Build_Raw (Z, Pts, Raw);
      Merged.Clear;
      for I in 1 .. Natural (Raw.Length) loop
         E := Raw.Element (I);
         if Has and then E.Start_T - Cur.End_T < Release - 1.0E-9 then
            Cur.End_T := E.End_T;
            Cur.End_Lat := E.End_Lat;
            Cur.End_Lon := E.End_Lon;
            Cur.End_Alt := E.End_Alt;
            if E.Max_Alt > Cur.Max_Alt then Cur.Max_Alt := E.Max_Alt; end if;
         else
            if Has then Merged.Append (Cur); end if;
            Cur := E;
            Has := True;
         end if;
      end loop;
      if Has then Merged.Append (Cur); end if;
      Confirmed.Clear;
      for I in 1 .. Natural (Merged.Length) loop
         E := Merged.Element (I);
         if E.End_T - E.Start_T >= Dwell - 1.0E-9 then
            Confirmed.Append (E);
         end if;
      end loop;
      return Confirmed;
   end Process_Zone;

   Pts : Point_Vectors.Vector;
   Zones : Zone_Vectors.Vector;
   Confirmed : Episode_Vectors.Vector;
   Report_F : File_Type;
   Breach_Count : Natural := 0;
   Total_Breach_Time : Long_Float := 0.0;

begin
   while Idx <= Argument_Count loop
      declare
         A : constant String := Argument (Idx);
      begin
         if A = "--dwell" then
            Idx := Idx + 1;
            if Idx > Argument_Count then raise Bad_Input with "--dwell needs seconds"; end if;
            Dwell_S := To_Float (Argument (Idx), "dwell");
         elsif A = "--release" then
            Idx := Idx + 1;
            if Idx > Argument_Count then raise Bad_Input with "--release needs seconds"; end if;
            Release_S := To_Float (Argument (Idx), "release");
         elsif A = "--report" then
            Idx := Idx + 1;
            if Idx > Argument_Count then raise Bad_Input with "--report needs a path"; end if;
            Report_Path := To_Unbounded_String (Argument (Idx));
         elsif A'Length > 0 and then A (A'First) = '-' then
            raise Bad_Input with "unknown option " & A;
         elsif Length (Flight_Path) = 0 then
            Flight_Path := To_Unbounded_String (A);
         elsif Length (Fence_Path) = 0 then
            Fence_Path := To_Unbounded_String (A);
         else
            raise Bad_Input with "too many positional arguments";
         end if;
      end;
      Idx := Idx + 1;
   end loop;
   if Length (Flight_Path) = 0 or else Length (Fence_Path) = 0 then
      raise Bad_Input with "usage: dronefence <flight-log> <fences> [--dwell SEC] [--release SEC] [--report CSV]";
   end if;
   if Dwell_S < 0.0 or else Release_S < 0.0 then
      raise Bad_Input with "dwell and release must be non-negative";
   end if;
   Read_Flight (To_String (Flight_Path), Pts);
   Read_Fences (To_String (Fence_Path), Zones);
   Put_Line ("dronefence 1.0 flight=" & To_String (Flight_Path) & " samples=" & Int_Img (Integer (Pts.Length))
             & " zones=" & Int_Img (Integer (Zones.Length)) & " dwell=" & Fmt (Dwell_S, 1)
             & "s release=" & Fmt (Release_S, 1) & "s");
   if Length (Report_Path) > 0 then
      Create (Report_F, Out_File, To_String (Report_Path));
      Put_Line (Report_F, "zone,entry_s,exit_s,duration_s,max_alt_m,entry_lat,entry_lon,exit_lat,exit_lon");
   end if;
   for I in 1 .. Natural (Zones.Length) loop
      declare
         ZI : constant Zone_Info := Zones.Element (I);
      begin
         Confirmed := Process_Zone (ZI.Shape, Pts, Dwell_S, Release_S);
         Put_Line ("ZONE " & To_String (ZI.Id) & " breaches=" & Int_Img (Natural (Confirmed.Length)));
         for K in 1 .. Natural (Confirmed.Length) loop
            declare
               E : constant Episode := Confirmed.Element (K);
            begin
               Breach_Count := Breach_Count + 1;
               Total_Breach_Time := Total_Breach_Time + (E.End_T - E.Start_T);
               Put_Line ("BREACH " & To_String (ZI.Id) & " " & Fmt (E.Start_T, 2) & " " & Fmt (E.End_T, 2)
                         & " " & Fmt (E.End_T - E.Start_T, 2) & " max_alt=" & Fmt (E.Max_Alt, 1)
                         & " entry=" & Fmt (E.Start_Lat, 6) & "," & Fmt (E.Start_Lon, 6)
                         & " exit=" & Fmt (E.End_Lat, 6) & "," & Fmt (E.End_Lon, 6));
               if Length (Report_Path) > 0 then
                  Put_Line (Report_F, To_String (ZI.Id) & "," & Fmt (E.Start_T, 2) & "," & Fmt (E.End_T, 2)
                            & "," & Fmt (E.End_T - E.Start_T, 2) & "," & Fmt (E.Max_Alt, 1)
                            & "," & Fmt (E.Start_Lat, 6) & "," & Fmt (E.Start_Lon, 6)
                            & "," & Fmt (E.End_Lat, 6) & "," & Fmt (E.End_Lon, 6));
               end if;
            end;
         end loop;
      end;
   end loop;
   if Length (Report_Path) > 0 then Close (Report_F); end if;
   Put_Line ("SUMMARY breaches=" & Int_Img (Breach_Count));
   Put_Line ("TOTAL_BREACH_S: " & Fmt (Total_Breach_Time, 2));
exception
   when E : Bad_Input =>
      if Is_Open (Report_F) then Close (Report_F); end if;
      Put_Line (Standard_Error, "error: " & Exception_Message (E));
      Set_Exit_Status (Failure);
   when E : others =>
      if Is_Open (Report_F) then Close (Report_F); end if;
      Put_Line (Standard_Error, "error: " & Exception_Message (E));
      Set_Exit_Status (Failure);
end Dronefence;
