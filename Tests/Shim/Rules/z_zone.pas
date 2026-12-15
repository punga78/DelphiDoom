{******************************************************************************}
{                                                                              }
{  DelphiDoom: test shim of z_zone for the rule tests}
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// Stands in for the real z_zone in DelphiDoom.Tests.Rules only: the zone tags and allocator calls (the real unit is the zone memory of the engine).
{$I Doom32.inc}
unit z_zone;

interface

const
  PU_STATIC = 1;
  PU_LEVEL = 50;

type
  /// <summary>
  ///   The zone calls of the real z_zone that the rules make (issue #273: no free delegate any more).
  /// </summary>
  TZoneRoutines = class sealed
  public
    /// <summary>
    ///   Gives zeroed memory from the heap: the tag and the owner do not matter in the rule tests.
    /// </summary>
    class function Z_Malloc(ASize: integer; ATag: integer; AUser: pointer): pointer; static;
    /// <summary>
    ///   Frees memory given by Z_Malloc.
    /// </summary>
    class procedure Z_Free(APointer: pointer); static;
    /// <summary>
    ///   Resizes memory given by Z_Malloc.
    /// </summary>
    class function Z_Realloc(APointer: pointer; ASize: integer; ATag: integer; AUser: pointer): pointer; static;
  end;

implementation

class function TZoneRoutines.Z_Malloc(ASize: integer; ATag: integer; AUser: pointer): pointer;
begin
  GetMem(Result, ASize);
  FillChar(Result^, ASize, 0);
end;

class procedure TZoneRoutines.Z_Free(APointer: pointer);
begin
  FreeMem(APointer);
end;

class function TZoneRoutines.Z_Realloc(APointer: pointer; ASize: integer; ATag: integer; AUser: pointer): pointer;
begin
  Result := APointer;
  ReallocMem(Result, ASize);
end;

end.
