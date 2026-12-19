{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the table of the songs (S_music)                       }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
{$I Doom32.inc}
unit DelphiDoom.Engine.Audio.MusicTable;

interface

uses
  DelphiDoom.Audio.Sound.Intf;

type
  /// <summary>
  ///   IMusicTable on S_music, nummusic and MAX_MUS of sounddata.pas: the table stays data of
  ///   the engine; the same code serves every game (the slots have the same fields)
  /// </summary>
  TEngineMusicTable = class(TInterfacedObject, IMusicTable)
  public
    /// <summary>
    ///   Returns the number of music slots in use, read from the global nummusic of the sound data
    ///   (TSoundDataState.nummusic).
    /// </summary>
    function GetCount: Integer;
    /// <summary>
    ///   Writes AValue into the global nummusic of the sound data, changing how many entries of the S_music table are
    ///   valid.
    /// </summary>
    procedure SetCount(AValue: Integer);
    /// <summary>
    ///   Returns MAX_MUS, the fixed size of the S_music array of the game.
    /// </summary>
    function Capacity: Integer;
    /// <summary>
    ///   Looks for the music whose S_music name matches AUpperName, scanning from slot 1 up to nummusic minus 1 with
    ///   the sound-name comparison of the audio library. Returns its index, or -1 when there is none.
    /// </summary>
    function FindByName(const AUpperName: string): Integer;
    /// <summary>
    ///   Fills slot AIndex of S_music with the name AName and the lump number ALumpNumber, replacing the previous
    ///   entry. No range check is made.
    /// </summary>
    procedure Define(AIndex: Integer; const AName: string; ALumpNumber: Integer);
  end;

implementation

uses
  sounddata,
  DelphiDoom.Audio.SoundNames;

{ TEngineMusicTable }

function TEngineMusicTable.GetCount: Integer;
begin
  Result := TSoundDataState.nummusic;
end;

procedure TEngineMusicTable.SetCount(AValue: Integer);
begin
  TSoundDataState.nummusic := AValue;
end;

function TEngineMusicTable.Capacity: Integer;
begin
  Result := MAX_MUS;
end;

function TEngineMusicTable.FindByName(const AUpperName: string): Integer;
var
  LIndex: Integer;
begin
  for LIndex := 1 to TSoundDataState.nummusic - 1 do
    if TSoundNames.MusicMatches(S_music[LIndex].name, AUpperName) then
    begin
      Result := LIndex;
      Exit;
    end;
  Result := -1;
end;

procedure TEngineMusicTable.Define(AIndex: Integer; const AName: string; ALumpNumber: Integer);
begin
  S_music[AIndex].name := AName;
  S_music[AIndex].lumpnum := ALumpNumber;
end;

end.
