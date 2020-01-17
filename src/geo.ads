package Geo is
   Max_Vertices : constant := 64;
   Max_Intervals : constant := 2 * Max_Vertices + 4;
   type Vertex is record
      Lat, Lon : Long_Float;
   end record;
   type Vertex_Array is array (1 .. Max_Vertices) of Vertex;
   type Zone is record
      Min_Alt, Max_Alt : Long_Float;
      Count : Natural := 0;
      Verts : Vertex_Array;
   end record;
   type Interval is record
      A, B : Long_Float;
   end record;
   type Interval_Array is array (1 .. Max_Intervals) of Interval;
   function Inside (Z : Zone; Lat, Lon, Alt : Long_Float) return Boolean;
   procedure Segment_Intervals
     (Z : Zone; Lat1, Lon1, Alt1, Lat2, Lon2, Alt2 : Long_Float;
      N : out Natural; Out_Intervals : out Interval_Array);
end Geo;
