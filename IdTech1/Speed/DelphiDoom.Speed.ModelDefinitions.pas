{******************************************************************************}
{                                                                              }
{  DelphiDoom: Speed library - the 3D models of Speed Haste as MODELDEF text   }
{  Copyright (C) 1995 by Noriaworks                                            }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom, GLSpeed)     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{  Port of WADSRC/MODELS/MODELDEF.txt of the fork: the same placement of the   }
{  cars and of the scenery, on the states of the actors that                   }
{  TSpeedActorDefinitions and TSpeedCarSpriteBuilder generate                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Speed.ModelDefinitions;

{$I DelphiDoom.Speed.inc}

interface

uses
  System.SysUtils;

const
  /// <summary>The scale of the models of the cars in MODELDEF (the X axis is mirrored)</summary>
  SPEED_CAR_MODEL_SCALE = 0.015;
  /// <summary>The scale of the models of the scenery in MODELDEF (1 / 81.92)</summary>
  SPEED_SCENERY_MODEL_SCALE = 0.01220703125;
  /// <summary>
  ///   The model of the states of the player: not a file of the game, the engine draws there the model of the car
  ///   chosen in the menu (gld_DrawPlayerModel of the fork)
  /// </summary>
  SPEED_PLAYER_CAR_MODEL = 'SPEEDPLAYERCAR.I3D';
  /// <summary>The states of the player of Doom that a driver shows (standing, running, attacking, pain)</summary>
  SPEED_PLAYER_STATES: array[0..8] of string = ('S_PLAY', 'S_PLAY_RUN1', 'S_PLAY_RUN2', 'S_PLAY_RUN3',
    'S_PLAY_RUN4', 'S_PLAY_ATK1', 'S_PLAY_ATK2', 'S_PLAY_PAIN', 'S_PLAY_PAIN2');

type
  /// <summary>Writes the MODELDEF lump that the converter of SPEEDH.JCL adds to the WAD (OpenGL draws the models)</summary>
  TSpeedModelDefinitions = class
  strict private
    class procedure AppendModel(const ABuilder: TStringBuilder; const AName: string;
      const AScaleX, AScale: Double); static;
    class procedure AppendState(const ABuilder: TStringBuilder; const AState, AModel: string); static;
    class function Contains(const AModels: TArray<string>; const AName: string): Boolean; static;
    class function TryScenery(const AName: string; out AType: Integer): Boolean; static;
  public
    /// <summary>
    ///   The text of the lump: a modeldef for each model of AModels that a car or the scenery uses, a state for
    ///   each car (state number n of SpeedCar is the car n of the table: its model is Model3d of RACING_CAR_DATA)
    ///   and for each model of the scenery XPRnnn.I3D (the state of SpeedScenerynn); when a car has a model, also
    ///   SPEED_PLAYER_CAR_MODEL on the states of the player (SPEED_PLAYER_STATES). Empty when no model is used.
    /// </summary>
    /// <param name="AModels">
    ///   The models that can be drawn (file names such as CAR0N0A.I3D, without folder, any case): only these get
    ///   a modeldef, because the engine loads every modeldef when it reads the lump
    /// </param>
    class function Build(const AModels: TArray<string>): string; static;
  end;

implementation

uses
  DelphiDoom.Racing.Types, DelphiDoom.Racing.CarData, DelphiDoom.Speed.ActorDefinitions;

const
  NEW_LINE = #13#10;
  SCENERY_PREFIX = 'XPR';
  MODEL_EXTENSION = '.I3D';

{ TSpeedModelDefinitions }

class procedure TSpeedModelDefinitions.AppendModel(const ABuilder: TStringBuilder; const AName: string;
  const AScaleX, AScale: Double);
begin
  ABuilder.Append('modeldef "').Append(AName).Append('"').Append(NEW_LINE);
  ABuilder.Append('{').Append(NEW_LINE);
  ABuilder.Append('  xoffset 0.0').Append(NEW_LINE);
  ABuilder.Append('  yoffset 0.0').Append(NEW_LINE);
  ABuilder.Append('  zoffset 0.0').Append(NEW_LINE);
  ABuilder.Append('  xscale ').Append(FloatToStr(AScaleX, TFormatSettings.Invariant)).Append(NEW_LINE);
  ABuilder.Append('  yscale ').Append(FloatToStr(AScale, TFormatSettings.Invariant)).Append(NEW_LINE);
  ABuilder.Append('  zscale ').Append(FloatToStr(AScale, TFormatSettings.Invariant)).Append(NEW_LINE);
  ABuilder.Append('}').Append(NEW_LINE);
end;

class procedure TSpeedModelDefinitions.AppendState(const ABuilder: TStringBuilder; const AState, AModel: string);
begin
  ABuilder.Append('state "').Append(AState).Append('"').Append(NEW_LINE);
  ABuilder.Append('{').Append(NEW_LINE);
  ABuilder.Append('  model "').Append(AModel).Append('"').Append(NEW_LINE);
  ABuilder.Append('  frame 0').Append(NEW_LINE);
  ABuilder.Append('}').Append(NEW_LINE);
end;

class function TSpeedModelDefinitions.Contains(const AModels: TArray<string>; const AName: string): Boolean;
var
  LName: string;
begin
  for LName in AModels do
    if SameText(LName, AName) then
      Exit(True);
  Result := False;
end;

class function TSpeedModelDefinitions.TryScenery(const AName: string; out AType: Integer): Boolean;
var
  LName: string;
begin
  LName := UpperCase(AName);
  AType := -1;
  // XPRnnn.I3D, as TSpeedCarSpriteBuilder.BuildScenery reads them
  if not (LName.StartsWith(SCENERY_PREFIX) and LName.EndsWith(MODEL_EXTENSION) and (Length(LName) = 10)) then
    Exit(False);
  AType := StrToIntDef('$' + Copy(LName, 4, 3), -1);
  Result := AType >= 0;
end;

class function TSpeedModelDefinitions.Build(const AModels: TArray<string>): string;
var
  LBuilder: TStringBuilder;
  LDefined: TArray<string>;
  LCar, LType: Integer;
  LModel: string;
  LAny: Boolean;
begin
  LBuilder := TStringBuilder.Create;
  try
    LBuilder.Append('// The 3D models of Speed Haste (generated by IdTech1\Speed, TSpeedModelDefinitions)').Append(NEW_LINE);
    LAny := False;
    LDefined := nil;
    for LCar := 0 to RACING_CAR_COUNT - 1 do
    begin
      LModel := UpperCase(RACING_CAR_DATA[LCar].Model3d);
      if not Contains(AModels, LModel) then
        Continue;
      if not Contains(LDefined, LModel) then
      begin
        AppendModel(LBuilder, LModel, -SPEED_CAR_MODEL_SCALE, SPEED_CAR_MODEL_SCALE);
        LDefined := LDefined + [LModel];
      end;
      AppendState(LBuilder, TSpeedActorDefinitions.StateName(SPEED_CAR_ACTOR, LCar), LModel);
      LAny := True;
    end;
    if LAny then
    begin
      // the player seen from outside: the car chosen in the menu, with the placement of the cars
      AppendModel(LBuilder, SPEED_PLAYER_CAR_MODEL, -SPEED_CAR_MODEL_SCALE, SPEED_CAR_MODEL_SCALE);
      for LModel in SPEED_PLAYER_STATES do
        AppendState(LBuilder, LModel, SPEED_PLAYER_CAR_MODEL);
    end;
    for LModel in AModels do
      if TryScenery(LModel, LType) and not Contains(LDefined, LModel) then
      begin
        AppendModel(LBuilder, UpperCase(LModel), SPEED_SCENERY_MODEL_SCALE, SPEED_SCENERY_MODEL_SCALE);
        LDefined := LDefined + [UpperCase(LModel)];
        AppendState(LBuilder, TSpeedActorDefinitions.StateName(TSpeedActorDefinitions.SceneryActorName(LType), 0),
          UpperCase(LModel));
        LAny := True;
      end;
    if LAny then
      Result := LBuilder.ToString
    else
      Result := '';
  finally
    LBuilder.Free;
  end;
end;

end.
