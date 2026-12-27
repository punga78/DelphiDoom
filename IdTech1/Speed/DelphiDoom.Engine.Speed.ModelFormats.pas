{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the I3D models of Speed Haste for gl_models            }
{  Copyright (C) 1995 by Noriaworks                                            }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom, GLSpeed)     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{  Port of TI3DModel.Create and LoadData (OPENGL/mdl_i3d.pas of the fork) and  }
{  of the I3D branch of TModel.Create (OPENGL/gl_models.pas)                   }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Speed.ModelFormats;

{$I Doom32.inc}

interface

uses
  System.SysUtils,
  d_delphi,
  mdl_base,
  dglOpenGL,
  DelphiDoom.Logging.Intf,
  DelphiDoom.Models.I3d.Intf, DelphiDoom.Models.I3dParser.Intf, DelphiDoom.Models.I3dCorrectionReader.Intf,
  DelphiDoom.Models.I3dModelRenderer.Intf,
  DelphiDoom.Speed.FileSource.Intf, DelphiDoom.Speed.ModelAppearances.Intf,
  DelphiDoom.Engine.Models.Formats.Intf;

type
  /// <summary>
  ///   The format I3D for gl_models: a MODELDEF entry with the extension .I3D is a TEngineSpeedModel read from
  ///   the files of the game (the models of SPEEDH.JCL, the corrections name.txt beside them). A model that is
  ///   missing or damaged is a warning and a model that draws nothing, not the I_Error of the fork: the
  ///   software renderer draws the same car with no picture.
  /// </summary>
  TEngineSpeedModelFormats = class(TInterfacedObject, IEngineModelFormats)
  strict private
    FFiles: ISpeedFileSource;
    FAppearances: ISpeedModelAppearances;
    FLog: ILog;
    FMapCoefficient: Double;
    FTextureFormat: TFunc<GLint>;
    FResetTextureCache: TProc;
    FParser: II3dParser;
    FCorrections: II3dCorrectionReader;
    FRenderer: II3dModelRenderer;
    function ReadModel(const AName: string): II3dModel;
  public
    /// <summary>
    ///   Keeps the files of the game, the appearances of the cars (nil: no car is special), the log, MAP_COEFF
    ///   of gl_defs, the internal format of the textures and what makes the engine forget its last texture.
    ///   EArgumentNilException when AFiles, ALog, ATextureFormat or AResetTextureCache is nil.
    /// </summary>
    constructor Create(const AFiles: ISpeedFileSource; const AAppearances: ISpeedModelAppearances;
      const ALog: ILog; const AMapCoefficient: Double; const ATextureFormat: TFunc<GLint>;
      const AResetTextureCache: TProc);
    /// <summary>
    ///   A model for a name that ends with .I3D (any case): offsets and scales divided by the map
    ///   coefficient, as the old TI3DModel.Create. The name SPEED_PLAYER_CAR_MODEL is not a file: it is the
    ///   car of the player (TEngineSpeedPlayerCarModel), whose models of the cars get the same placement.
    ///   False for any other extension.
    /// </summary>
    function TryCreate(const AName: string; const AXoffset, AYoffset, AZoffset: float;
      const AXscale, AYscale, AZscale: float; out AModel: TBaseModel): Boolean;
  end;

implementation

uses
  DelphiDoom.Models.Types,
  DelphiDoom.Models.I3d.Factory,
  DelphiDoom.Speed.ModelDefinitions,
  DelphiDoom.Engine.Speed.Model,
  DelphiDoom.Engine.Speed.PlayerCarModel;

resourcestring
  SSpeedModelFormatsNilFiles = 'AFiles';
  SSpeedModelFormatsNilLog = 'ALog';
  SSpeedModelFormatsNilFormat = 'ATextureFormat';
  SSpeedModelFormatsNilReset = 'AResetTextureCache';
  SSpeedModelFormatsFound = '  Found external model %s'#13#10;
  SSpeedModelFormatsMissing = 'TEngineSpeedModelFormats: can not find model %s'#13#10;
  SSpeedModelFormatsDamaged = 'TEngineSpeedModelFormats: the model %s is damaged (%s)'#13#10;
  SSpeedModelFormatsBadCorrections = 'TEngineSpeedModelFormats: the corrections %s are not read (%s)'#13#10;

const
  I3D_EXTENSION = '.I3D';
  CORRECTIONS_EXTENSION = '.txt';

{ TEngineSpeedModelFormats }

constructor TEngineSpeedModelFormats.Create(const AFiles: ISpeedFileSource;
  const AAppearances: ISpeedModelAppearances; const ALog: ILog; const AMapCoefficient: Double;
  const ATextureFormat: TFunc<GLint>; const AResetTextureCache: TProc);
begin
  inherited Create;
  if not Assigned(AFiles) then
    raise EArgumentNilException.Create(SSpeedModelFormatsNilFiles);
  if not Assigned(ALog) then
    raise EArgumentNilException.Create(SSpeedModelFormatsNilLog);
  if not Assigned(ATextureFormat) then
    raise EArgumentNilException.Create(SSpeedModelFormatsNilFormat);
  if not Assigned(AResetTextureCache) then
    raise EArgumentNilException.Create(SSpeedModelFormatsNilReset);
  FFiles := AFiles;
  FAppearances := AAppearances;
  FLog := ALog;
  FMapCoefficient := AMapCoefficient;
  FTextureFormat := ATextureFormat;
  FResetTextureCache := AResetTextureCache;
  FParser := TI3dFactory.CreateParser;
  FCorrections := TI3dFactory.CreateCorrectionReader;
  FRenderer := TI3dFactory.CreateRenderer;
end;

function TEngineSpeedModelFormats.ReadModel(const AName: string): II3dModel;
var
  LFileName, LCorrectionsName: string;
  LBytes: TBytes;
begin
  Result := nil;
  LFileName := ExtractFileName(AName);
  if not FFiles.TryRead(LFileName, LBytes) then
  begin
    FLog.Warning(Format(SSpeedModelFormatsMissing, [AName]));
    Exit;
  end;
  try
    Result := FParser.Parse(LBytes);
  except
    on E: EModelsException do
    begin
      FLog.Warning(Format(SSpeedModelFormatsDamaged, [AName, E.Message]));
      Exit(nil);
    end;
  end;
  // the corrections of the model, beside it with the extension .txt (the old LoadData)
  LCorrectionsName := ChangeFileExt(LFileName, CORRECTIONS_EXTENSION);
  if FFiles.TryRead(LCorrectionsName, LBytes) then
    try
      Result.ApplyCorrections(FCorrections.Parse(TEncoding.ANSI.GetString(LBytes)));
    except
      on E: EModelsException do
        FLog.Warning(Format(SSpeedModelFormatsBadCorrections, [LCorrectionsName, E.Message]));
    end;
end;

function TEngineSpeedModelFormats.TryCreate(const AName: string; const AXoffset, AYoffset, AZoffset: float;
  const AXscale, AYscale, AZscale: float; out AModel: TBaseModel): Boolean;
var
  LPlacement: TModelPlacement;
begin
  AModel := nil;
  if not SameText(ExtractFileExt(AName), I3D_EXTENSION) then
    Exit(False);
  FLog.Info(Format(SSpeedModelFormatsFound, [AName]));
  LPlacement.OffsetX := AXoffset / FMapCoefficient;
  LPlacement.OffsetY := AYoffset / FMapCoefficient;
  LPlacement.OffsetZ := AZoffset / FMapCoefficient;
  LPlacement.ScaleX := AXscale / FMapCoefficient;
  LPlacement.ScaleY := AYscale / FMapCoefficient;
  LPlacement.ScaleZ := AZscale / FMapCoefficient;
  if SameText(ExtractFileName(AName), SPEED_PLAYER_CAR_MODEL) and Assigned(FAppearances) then
    // not a file: the states of the player draw the model of the car chosen in the menu, with this placement
    AModel := TEngineSpeedPlayerCarModel.CreateModel(FAppearances,
      function(AFileName: string): TBaseModel
      begin
        Result := TEngineSpeedModel.CreateModel(ReadModel(AFileName), FRenderer, LPlacement, FMapCoefficient,
          FAppearances, FFiles.Textures, FTextureFormat, FResetTextureCache);
      end)
  else
    AModel := TEngineSpeedModel.CreateModel(ReadModel(AName), FRenderer, LPlacement, FMapCoefficient,
      FAppearances, FFiles.Textures, FTextureFormat, FResetTextureCache);
  Result := True;
end;

end.
