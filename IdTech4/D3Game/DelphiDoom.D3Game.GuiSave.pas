{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - a gui in a save game                      }
{                                                                              }
{  Port of Doom 3 (id Software): game\gamesys\SaveGame.cpp                     }
{  (idSaveGame::WriteUserInterface, idRestoreGame::ReadUserInterface).         }
{  Based on the Doom 3 GPL Source Code (id Software).                          }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.           }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.GuiSave;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Game.HudGui.Intf, DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>
  ///   WriteUserInterface and ReadUserInterface: a gui is its name (empty for none), whether it is unique and the
  ///   block of <c>ID3HudGui.SaveState</c> (its length, then its bytes). The original finds the gui by its name
  ///   (uiManager->FindGui); the restore here goes over the map populated again, whose spawn found the gui already,
  ///   so the gui of the caller reads the block.
  /// </summary>
  TD3GuiSave = class sealed
  public
    /// <summary>The largest block of a gui the restore accepts</summary>
    const MaxBlockLength = 1 shl 24;
    /// <summary>idSaveGame::WriteUserInterface: nil writes the empty name</summary>
    class procedure WriteUserInterface(const ASave: ID3SaveGame; const AGui: ID3HudGui; const AName: AnsiString;
      const AUnique: Boolean); static;
    /// <summary>
    ///   idRestoreGame::ReadUserInterface into the gui of the caller, then <c>StateChanged( time )</c>; the name read
    ///   (empty: no gui in the save, nothing else is read). A gui in the save and none here (nil) reads the block and
    ///   drops it; a block that the gui cannot read is an error of the restore, as in the original.
    /// </summary>
    class function ReadUserInterface(const ARestore: ID3RestoreGame; const AGui: ID3HudGui;
      const ATime: Integer): AnsiString; static;
  end;

implementation

uses
  System.SysUtils;

const
  SBadBlock = 'idRestoreGame::ReadUserInterface: a gui of %d bytes';
  SFailed: AnsiString = 'idSaveGame::ReadUserInterface: ui failed to read properly';

class procedure TD3GuiSave.WriteUserInterface(const ASave: ID3SaveGame; const AGui: ID3HudGui;
  const AName: AnsiString; const AUnique: Boolean);
var
  LData: TBytes;
begin
  if not Assigned(AGui) then
  begin
    ASave.WriteString('');
    Exit;
  end;
  ASave.WriteString(AName);
  ASave.WriteBool(AUnique);
  LData := AGui.SaveState;
  ASave.WriteInt(Length(LData));
  if Length(LData) > 0 then
    ASave.Write(LData[0], Length(LData));
end;

class function TD3GuiSave.ReadUserInterface(const ARestore: ID3RestoreGame; const AGui: ID3HudGui;
  const ATime: Integer): AnsiString;
var
  LLength: Integer;
  LData: TBytes;
begin
  Result := ARestore.ReadString;
  if Result = '' then
    Exit;
  ARestore.ReadBool;
  LLength := ARestore.ReadInt;
  if (LLength < 0) or (LLength > MaxBlockLength) then
    ARestore.Error(AnsiString(Format(SBadBlock, [LLength])));
  SetLength(LData, LLength);
  if LLength > 0 then
    ARestore.Read(LData[0], LLength);
  if not Assigned(AGui) then
    Exit;
  if not AGui.RestoreState(LData) then
    ARestore.Error(SFailed);
  AGui.StateChanged(ATime);
end;

end.
