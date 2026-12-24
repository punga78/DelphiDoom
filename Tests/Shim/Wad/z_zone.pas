{******************************************************************************}
{                                                                              }
{  DelphiDoom: test shim of z_zone for the WAD tests (issue #283)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// Stands in for the real z_zone where the test compiles the real w_wad. The tests do not cache lumps: every call
// that would need the zone memory fails.
unit z_zone;

{$I Doom32.inc}

interface

uses
  System.SysUtils;

const
  PU_STATIC = 1;
  PU_CACHE = 101;

type
  /// <summary>The zone calls of the real z_zone that w_wad makes</summary>
  TZoneRoutines = class sealed
  public
    /// <summary>Not used by the tests</summary>
    class function Z_Malloc(ASize: integer; ATag: integer; AUser: pointer): pointer; static;
    /// <summary>Not used by the tests</summary>
    class procedure Z_Free(APointer: pointer); static;
    /// <summary>Not used by the tests</summary>
    class procedure Z_ChangeTag(APointer: pointer; ATag: integer); static;
    /// <summary>Not used by the tests</summary>
    class procedure Z_MoveUsers(AOldUsers: pointer; ASize: integer; ANewUsers: pointer); static;
  end;

implementation

const
  SNoZone = 'The test shim of z_zone has no zone memory';

class function TZoneRoutines.Z_Malloc(ASize: integer; ATag: integer; AUser: pointer): pointer;
begin
  raise ENotSupportedException.Create(SNoZone);
end;

class procedure TZoneRoutines.Z_Free(APointer: pointer);
begin
  raise ENotSupportedException.Create(SNoZone);
end;

class procedure TZoneRoutines.Z_ChangeTag(APointer: pointer; ATag: integer);
begin
  raise ENotSupportedException.Create(SNoZone);
end;

class procedure TZoneRoutines.Z_MoveUsers(AOldUsers: pointer; ASize: integer; ANewUsers: pointer);
begin
  raise ENotSupportedException.Create(SNoZone);
end;

end.
