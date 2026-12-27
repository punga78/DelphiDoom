{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - the names of the lumps the resource tools write    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.LumpNames;

{$I DelphiDoom.Mcp.inc}

interface

type
  /// <summary>The rules of the names of the lumps (8 characters) and of the sprites (frames and rotations)</summary>
  TMcpLumpNames = class sealed
  public
    /// <summary>
    ///   AName in upper case when it is 1 to 8 letters, digits or one of [ ] - _ \ ^;
    ///   EMcpToolException otherwise
    /// </summary>
    class function Check(const AName: string): string; static;
    /// <summary>
    ///   AName in upper case when it is the name of a sprite: four characters, a frame (A to Z, [, \ or ]),
    ///   a rotation 0 to 8, and optionally a second frame and rotation 1 to 8 (the mirrored one);
    ///   EMcpToolException otherwise
    /// </summary>
    class function CheckSprite(const AName: string): string; static;
  end;

implementation

uses
  System.SysUtils,
  DelphiDoom.Mcp.Types;

const
  MAX_LUMP_NAME = 8;
  NAME_CHARACTERS = ['A'..'Z', '0'..'9', '[', ']', '-', '_', '\', '^'];
  FRAME_CHARACTERS = ['A'..'Z', '[', '\', ']'];
  SPRITE_NAME_SHORT = 6;
  SPRITE_NAME_LONG = 8;

resourcestring
  SBadName = 'The lump name "%s" is not valid: 1 to 8 letters, digits or [ ] - _ \ ^';
  SBadSprite = 'The sprite name "%s" is not valid: 4 characters, a frame A-Z, a rotation 0-8 ' +
    'and optionally a second frame and a rotation 1-8 (such as TROOA1 or TROOA2A8)';

{ TMcpLumpNames }

class function TMcpLumpNames.Check(const AName: string): string;
var
  LCharacter: Char;
begin
  Result := UpperCase(AName);
  if (Length(Result) = 0) or (Length(Result) > MAX_LUMP_NAME) then
    raise EMcpToolException.CreateFmt(SBadName, [AName]);
  for LCharacter in Result do
    if not CharInSet(LCharacter, NAME_CHARACTERS) then
      raise EMcpToolException.CreateFmt(SBadName, [AName]);
end;

class function TMcpLumpNames.CheckSprite(const AName: string): string;
begin
  Result := Check(AName);
  if not (Length(Result) in [SPRITE_NAME_SHORT, SPRITE_NAME_LONG]) or
    not CharInSet(Result[5], FRAME_CHARACTERS) or not CharInSet(Result[6], ['0'..'8']) then
    raise EMcpToolException.CreateFmt(SBadSprite, [AName]);
  if (Length(Result) = SPRITE_NAME_LONG) and
    (not CharInSet(Result[7], FRAME_CHARACTERS) or not CharInSet(Result[8], ['1'..'8']) or (Result[6] = '0')) then
    raise EMcpToolException.CreateFmt(SBadSprite, [AName]);
end;

end.
