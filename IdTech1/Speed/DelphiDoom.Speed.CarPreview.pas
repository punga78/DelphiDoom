{******************************************************************************}
{                                                                              }
{  DelphiDoom: speed library - the car of the menu, turning                    }
{  Copyright (C) 1995 by Noriaworks                                            }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom, GLSpeed)     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{  Port of the use of the models in mn_drawmodel.pas of GLSpeed: the fork drew }
{  the I3D model of the car with r_soft3d; here it is the rasterizer of the    }
{  sprites of the cars (TSpeedCarSpriteRenderer) seen from any side            }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Speed.CarPreview;

{$I DelphiDoom.Speed.inc}

interface

uses
  System.SysUtils, System.Generics.Collections,
  DelphiDoom.Logging.Intf, DelphiDoom.Models.I3dMeshBuilder.Intf, DelphiDoom.Models.I3dModelRenderer.Intf,
  DelphiDoom.Models.I3dParser.Intf, DelphiDoom.Speed.FileSource.Intf, DelphiDoom.Speed.GamePalettes.Intf,
  DelphiDoom.Speed.CarPictures.Types, DelphiDoom.Speed.CarSpriteRenderer, DelphiDoom.Speed.CarPreview.Intf;

const
  /// <summary>The sides of a whole turn of the car in the menu</summary>
  SPEED_CAR_PREVIEW_STEPS = 64;

type
  /// <summary>
  ///   The car of the menu where it is chosen: its I3D model (the one that the table of the cars names) drawn from
  ///   SPEED_CAR_PREVIEW_STEPS sides with its livery, or with the colors of its variant when the data folder has no
  ///   textures. A model is read and parsed once; the pictures of the last car are kept, so a turn is drawn once.
  ///   A model that is missing or damaged is a warning, once, and the car has no picture
  /// </summary>
  TSpeedCarPreview = class(TInterfacedObject, ISpeedCarPreview)
  strict private
    FParser: II3dParser;
    FRenderer: II3dModelRenderer;
    FMeshFactory: TFunc<II3dMeshBuilder>;
    FFiles: ISpeedFileSource;
    FPalettes: ISpeedGamePalettes;
    FLog: ILog;
    FAxes: TSpeedModelAxes;
    FLength: Single;
    FPitch: Single;
    FTransparent: Byte;
    FRenderers: TObjectDictionary<string, TSpeedCarSpriteRenderer>;
    FFailed: TList<string>;
    FPictures: TDictionary<Integer, TSpeedCarSpriteImage>;
    FPictureCar: Integer;
    FPlayPal: TBytes;
    FColorMap: TBytes;
    function TryGetRenderer(const AModelName: string; out ARenderer: TSpeedCarSpriteRenderer): Boolean;
    procedure Reject(const AModelName, AReason: string);
    function Draw(const ARenderer: TSpeedCarSpriteRenderer; ACar, AStep: Integer): TSpeedCarSpriteImage;
  public
    /// <summary>
    ///   Keeps the services that read and draw the models; the pictures are ALength pixels long, seen from APitch
    ///   degrees over the horizon. Raises EArgumentNilException when a service is nil
    /// </summary>
    /// <param name="AMeshFactory">Makes a new mesh builder for each model (it keeps the triangles)</param>
    /// <param name="AFiles">The files of the models and the textures of the cars (the converter of SPEEDH.JCL)</param>
    /// <param name="APalettes">The colors of the game, read at the first picture</param>
    /// <param name="ALog">Where a model that cannot be drawn is reported</param>
    constructor Create(const AParser: II3dParser; const ARenderer: II3dModelRenderer;
      const AMeshFactory: TFunc<II3dMeshBuilder>; const AFiles: ISpeedFileSource;
      const APalettes: ISpeedGamePalettes; const ALog: ILog; const AAxes: TSpeedModelAxes;
      ALength, APitch: Single; ATransparent: Byte);
    /// <summary>Frees the renderers of the models and the pictures kept</summary>
    destructor Destroy; override;
    /// <summary>How many sides a whole turn of the car has (SPEED_CAR_PREVIEW_STEPS)</summary>
    function StepCount: Integer;
    /// <summary>
    ///   The picture of car ACar seen from the side AStep (modulo StepCount); False when the car is out of the table,
    ///   its model cannot be drawn or the palettes of the game are not there yet
    /// </summary>
    function TryPicture(ACar, AStep: Integer; out AImage: TSpeedCarSpriteImage): Boolean;
    /// <summary>The index of the pictures that means "no pixel"</summary>
    function TransparentIndex: Byte;
  end;

implementation

uses
  DelphiDoom.Models.Types, DelphiDoom.Speed.Intf, DelphiDoom.Racing.Types, DelphiDoom.Racing.CarData,
  DelphiDoom.Speed.CarSpriteBuilder;

resourcestring
  SSpeedPreviewNoModel = 'The model %s of the car %d is not in the data: the menu does not show it'#13#10;
  SSpeedPreviewBadModel = 'The model %s of the car %d cannot be read (%s): the menu does not show it'#13#10;

constructor TSpeedCarPreview.Create(const AParser: II3dParser; const ARenderer: II3dModelRenderer;
  const AMeshFactory: TFunc<II3dMeshBuilder>; const AFiles: ISpeedFileSource;
  const APalettes: ISpeedGamePalettes; const ALog: ILog; const AAxes: TSpeedModelAxes;
  ALength, APitch: Single; ATransparent: Byte);
begin
  inherited Create;
  if not Assigned(AParser) then
    raise EArgumentNilException.Create('AParser');
  if not Assigned(ARenderer) then
    raise EArgumentNilException.Create('ARenderer');
  if not Assigned(AMeshFactory) then
    raise EArgumentNilException.Create('AMeshFactory');
  if not Assigned(AFiles) then
    raise EArgumentNilException.Create('AFiles');
  if not Assigned(APalettes) then
    raise EArgumentNilException.Create('APalettes');
  if not Assigned(ALog) then
    raise EArgumentNilException.Create('ALog');
  FParser := AParser;
  FRenderer := ARenderer;
  FMeshFactory := AMeshFactory;
  FFiles := AFiles;
  FPalettes := APalettes;
  FLog := ALog;
  FAxes := AAxes;
  FLength := ALength;
  FPitch := APitch;
  FTransparent := ATransparent;
  FRenderers := TObjectDictionary<string, TSpeedCarSpriteRenderer>.Create([doOwnsValues]);
  FFailed := TList<string>.Create;
  FPictures := TDictionary<Integer, TSpeedCarSpriteImage>.Create;
  FPictureCar := -1;
end;

destructor TSpeedCarPreview.Destroy;
begin
  FPictures.Free;
  FFailed.Free;
  FRenderers.Free;
  inherited Destroy;
end;

function TSpeedCarPreview.StepCount: Integer;
begin
  Result := SPEED_CAR_PREVIEW_STEPS;
end;

function TSpeedCarPreview.TransparentIndex: Byte;
begin
  Result := FTransparent;
end;

function TSpeedCarPreview.TryGetRenderer(const AModelName: string; out ARenderer: TSpeedCarSpriteRenderer): Boolean;
var
  LModel: TBytes;
begin
  Result := FRenderers.TryGetValue(AModelName, ARenderer);
  if Result or (FFailed.IndexOf(AModelName) >= 0) then
    Exit;
  if not FFiles.TryRead(AModelName, LModel) then
  begin
    FFailed.Add(AModelName);
    FLog.Warning(Format(SSpeedPreviewNoModel, [AModelName, FPictureCar]));
    Exit;
  end;
  ARenderer := nil;
  try
    ARenderer := TSpeedCarSpriteRenderer.Create(FParser, FRenderer, FMeshFactory(), FPlayPal, FColorMap,
      FTransparent, FAxes, FLength, FPitch);
    ARenderer.Load(LModel);
  except
    // a damaged model (EModelsException) or palettes too short (EArgumentException): the menu goes on
    on E: EModelsException do
    begin
      FreeAndNil(ARenderer);
      Reject(AModelName, E.Message);
      Exit;
    end;
    on E: EArgumentException do
    begin
      FreeAndNil(ARenderer);
      Reject(AModelName, E.Message);
      Exit;
    end;
  end;
  FRenderers.Add(AModelName, ARenderer);
  Result := True;
end;

procedure TSpeedCarPreview.Reject(const AModelName, AReason: string);
begin
  FFailed.Add(AModelName);
  FLog.Warning(Format(SSpeedPreviewBadModel, [AModelName, FPictureCar, AReason]));
end;

function TSpeedCarPreview.Draw(const ARenderer: TSpeedCarSpriteRenderer; ACar, AStep: Integer): TSpeedCarSpriteImage;
var
  LVariant: Integer;
  LTextures: ISpeedTextureSource;
begin
  // the cars of a family share one model: the livery of this car goes on it before every picture
  LVariant := ACar mod SPEED_CAR_VARIANTS;
  ARenderer.ClearTextureOverrides;
  LTextures := FFiles.Textures;
  if Assigned(LTextures) then
  begin
    // the textures of the data: true colors, no variant (as the sprites of the race)
    LVariant := 0;
    TSpeedCarSpriteBuilder.ApplyLivery(ARenderer, LTextures, ACar);
  end;
  Result := ARenderer.RenderAngle(AStep * 2 * Pi / SPEED_CAR_PREVIEW_STEPS, LVariant);
end;

function TSpeedCarPreview.TryPicture(ACar, AStep: Integer; out AImage: TSpeedCarSpriteImage): Boolean;
var
  LRenderer: TSpeedCarSpriteRenderer;
  LStep: Integer;
  LModelName: string;
begin
  AImage := Default(TSpeedCarSpriteImage);
  Result := False;
  if (ACar < 0) or (ACar >= RACING_CAR_COUNT) then
    Exit;
  LStep := AStep mod SPEED_CAR_PREVIEW_STEPS;
  if LStep < 0 then
    Inc(LStep, SPEED_CAR_PREVIEW_STEPS);
  if ACar <> FPictureCar then
  begin
    // only the turn of the car on the screen is kept
    FPictures.Clear;
    FPictureCar := ACar;
  end;
  if FPictures.TryGetValue(LStep, AImage) then
    Exit(True);
  if (Length(FPlayPal) = 0) and not FPalettes.TryGetPalettes(FPlayPal, FColorMap) then
    Exit;
  LModelName := RACING_CAR_DATA[ACar].Model3d;
  if not TryGetRenderer(LModelName, LRenderer) then
    Exit;
  try
    AImage := Draw(LRenderer, ACar, LStep);
  except
    // a model with no vertex cannot be drawn (TSpeedCarSpriteRenderer.RenderAngle): no picture, the menu goes on
    on E: EInvalidOpException do
    begin
      FRenderers.Remove(LModelName);
      Reject(LModelName, E.Message);
      AImage := Default(TSpeedCarSpriteImage);
      Exit;
    end;
  end;
  FPictures.Add(LStep, AImage);
  Result := True;
end;

end.
