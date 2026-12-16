{******************************************************************************}
{                                                                              }
{  DelphiDoom: war library - the state of the whole game of the scenes         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.War.Ui.GameSnapshot;

{$I DelphiDoom.War.inc}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.War.Ui.Intf, DelphiDoom.War.Ui.Game;

type
  /// <summary>
  ///   The state of a game of the scenes taken between two frames and put back into a new game made the same way (the
  ///   snapshot of a saved game, issue #253): the times of the manager, the settings, the input, the immediate
  ///   interface, then the scene, which must be a campaign map that can keep its state (IWarSnapshotScene: the map, its
  ///   interface and its model with the generator). Any other moment (a menu of the title, a briefing, a film, a custom
  ///   map, a scene asked for and not entered yet, a drawing of debug) has no snapshot: Capture gives no bytes and the
  ///   saved game is the history only. Restore enters the map of the snapshot at once, without playing its frames
  /// </summary>
  TWarGameSnapshot = class sealed
  strict private
    class procedure SaveSettings(const AStream: TStream; const ASettings: IWarGameSettings); static;
    class procedure LoadSettings(const AStream: TStream; const ASettings: IWarGameSettings); static;
  public
    /// <summary>The state of the game, or no bytes if this moment cannot be kept</summary>
    class function Capture(const AGame: TWarUiGame): TBytes; static;
    /// <summary>
    ///   Puts the state into AGame, a game just made by the same builder: the map of the snapshot enters in place of
    ///   whatever was going to start. EWarException if the bytes are not a state that this game can take; the game is
    ///   then to be thrown away
    /// </summary>
    class procedure Restore(const AGame: TWarUiGame; const AData: TBytes); static;
  end;

implementation

uses
  DelphiDoom.War.Types, DelphiDoom.War.StreamFields;

const
  // 'WGS1'
  GAME_SIGNATURE: Cardinal = $31534757;

resourcestring
  SWarGameSnapshotBadData = 'The data are not a saved state of the game';
  SWarGameSnapshotNoScene = 'The map %d of the saved state cannot take it back';

{ TWarGameSnapshot }

class procedure TWarGameSnapshot.SaveSettings(const AStream: TStream; const ASettings: IWarGameSettings);
begin
  TWarStreamFields.WriteBoolean(AStream, ASettings.CheatsEnabled);
  TWarStreamFields.WriteBoolean(AStream, ASettings.MusicEnabled);
  TWarStreamFields.WriteBoolean(AStream, ASettings.SoundEnabled);
  TWarStreamFields.WriteSingle(AStream, ASettings.GetGlobalScale);
  TWarStreamFields.WriteSingle(AStream, ASettings.GetGlobalSpeed);
  TWarStreamFields.WriteSingle(AStream, ASettings.GetMusicVolume);
  TWarStreamFields.WriteSingle(AStream, ASettings.GetSoundVolume);
end;

class procedure TWarGameSnapshot.LoadSettings(const AStream: TStream; const ASettings: IWarGameSettings);
begin
  ASettings.CheatsEnabled := TWarStreamFields.ReadBoolean(AStream);
  ASettings.MusicEnabled := TWarStreamFields.ReadBoolean(AStream);
  ASettings.SoundEnabled := TWarStreamFields.ReadBoolean(AStream);
  ASettings.SetGlobalScale(TWarStreamFields.ReadSingle(AStream));
  ASettings.SetGlobalSpeed(TWarStreamFields.ReadSingle(AStream));
  ASettings.SetMusicVolume(TWarStreamFields.ReadSingle(AStream));
  ASettings.SetSoundVolume(TWarStreamFields.ReadSingle(AStream));
end;

class function TWarGameSnapshot.Capture(const AGame: TWarUiGame): TBytes;
var
  LScene: IWarSnapshotScene;
  LStream: TBytesStream;
begin
  Result := nil;
  if AGame.Manager.HasPendingScene or (not Supports(AGame.Manager.Scene, IWarSnapshotScene, LScene)) or
    (not LScene.CanSaveState) then
    Exit;
  LStream := TBytesStream.Create;
  try
    TWarStreamFields.WriteCardinal(LStream, GAME_SIGNATURE);
    TWarStreamFields.WriteInteger(LStream, LScene.SnapshotMapType);
    AGame.Manager.SaveTo(LStream);
    SaveSettings(LStream, AGame.Settings);
    AGame.Input.SaveTo(LStream);
    AGame.Imui.SaveTo(LStream);
    LScene.SaveState(LStream);
    Result := Copy(LStream.Bytes, 0, Integer(LStream.Size));
  finally
    LStream.Free;
  end;
end;

class procedure TWarGameSnapshot.Restore(const AGame: TWarUiGame; const AData: TBytes);
var
  LStream: TBytesStream;
  LMapType: Integer;
  LScene: IWarSnapshotScene;
begin
  LStream := TBytesStream.Create(AData);
  try
    try
      if TWarStreamFields.ReadCardinal(LStream) <> GAME_SIGNATURE then
        raise EWarException.Create(SWarGameSnapshotBadData);
      LMapType := TWarStreamFields.ReadInteger(LStream);
      // the map enters as the manager makes it enter when it is asked for (what the builder was going to start is
      // forgotten), then everything it made is replaced by what was saved
      AGame.Manager.EnterCampaignMap(LMapType);
      if (not Supports(AGame.Manager.Scene, IWarSnapshotScene, LScene)) or (not LScene.CanSaveState) or
        (LScene.SnapshotMapType <> LMapType) then
        raise EWarException.CreateFmt(SWarGameSnapshotNoScene, [LMapType]);
      AGame.Manager.LoadFrom(LStream);
      LoadSettings(LStream, AGame.Settings);
      AGame.Input.LoadFrom(LStream);
      AGame.Imui.LoadFrom(LStream);
      LScene.LoadState(LStream);
    except
      on EStreamError do
        raise EWarException.Create(SWarGameSnapshotBadData);
    end;
    if LStream.Position <> LStream.Size then
      raise EWarException.Create(SWarGameSnapshotBadData);
  finally
    LStream.Free;
  end;
end;

end.
