with Ada.Text_IO; use Ada.Text_IO;
with Ada.Command_Line; use Ada.Command_Line;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Ada.Long_Float_Text_IO;
with Ada.Strings;
with Ada.Strings.Fixed;

procedure Dronefence is
   Bad_Input : exception;
   Flight_Path, Fence_Path, Report_Path : Unbounded_String;
   Dwell_S, Release_S : Long_Float := 5.0;
   Idx : Positive := 1;

   function Fmt (V : Long_Float; Aft : Natural) return String is
      Buf : String (1 .. 64) := (others => ' ');
   begin
      Ada.Long_Float_Text_IO.Put (Buf, V, Fore => 1, Aft => Aft, Exp => 0);
      return Ada.Strings.Fixed.Trim (Buf, Ada.Strings.Both);
   end Fmt;

   function To_Float (S, What : String) return Long_Float is
   begin
      if S = "" then raise Bad_Input with "missing " & What; end if;
      return Long_Float'Value (S);
   exception
      when Constraint_Error => raise Bad_Input with "invalid " & What & ": " & S;
   end To_Float;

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
   Put_Line ("dronefence 0.1 flight=" & To_String (Flight_Path) & " fences=" & To_String (Fence_Path)
             & " dwell=" & Fmt (Dwell_S, 1) & "s release=" & Fmt (Release_S, 1) & "s");
exception
   when E : Bad_Input =>
      Put_Line (Standard_Error, "error: " & Exception_Message (E));
      Set_Exit_Status (Failure);
end Dronefence;
