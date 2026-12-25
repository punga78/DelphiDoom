{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom formats library - the size of a frame of the sets of       }
{  sprites of the battlescape Derived from OpenXcom (the OpenXcom Developers), }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version; see Games\Xcom\Formats\README.md for the         }
{  license of this unit                                                        }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Xcom.SpriteFrameSize;

{$I DelphiDoom.Xcom.inc}

interface

type
  /// <summary>
  ///   A .PCK does not say how large its frames are: the game knows it by the name of the file
  ///   (Mod::loadBattlescapeResources)
  /// </summary>
  TXcomSpriteFrameSize = record
    Width: Integer;
    Height: Integer;
    /// <summary>
    ///   The size of the frames of a set, by its file name with or without a folder: 32 x 48 for BIGOBS.PCK,
    ///   128 x 64 for X1.PCK, 32 x 40 for the others
    /// </summary>
    class function ForSet(const AFileName: string): TXcomSpriteFrameSize; static;
  end;

implementation

uses
  System.SysUtils;

const
  FRAME_WIDTH = 32;
  FRAME_HEIGHT = 40;
  BIG_OBJECTS_SET = 'BIGOBS.PCK';
  BIG_OBJECTS_HEIGHT = 48;
  EXPLOSIONS_SET = 'X1.PCK';
  EXPLOSIONS_WIDTH = 128;
  EXPLOSIONS_HEIGHT = 64;

class function TXcomSpriteFrameSize.ForSet(const AFileName: string): TXcomSpriteFrameSize;
var
  LParts: TArray<string>;
  LName: string;
begin
  LParts := AFileName.Replace('/', '\').Split(['\']);
  LName := '';
  if Length(LParts) > 0 then
    LName := LParts[High(LParts)];
  Result.Width := FRAME_WIDTH;
  Result.Height := FRAME_HEIGHT;
  if SameText(LName, BIG_OBJECTS_SET) then
    Result.Height := BIG_OBJECTS_HEIGHT
  else if SameText(LName, EXPLOSIONS_SET) then
  begin
    Result.Width := EXPLOSIONS_WIDTH;
    Result.Height := EXPLOSIONS_HEIGHT;
  end;
end;

end.
