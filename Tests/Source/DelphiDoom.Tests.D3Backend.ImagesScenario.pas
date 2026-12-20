{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the scenarios of the images       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.ImagesScenario;

{$I DelphiDoom.D3Backend.inc}

// Runs a scenario of Tests\Data\D3Backend\images on TD3GlImage, TD3ImageGenerators and TD3GlState with the recording
// device and writes the same lines as Tools\Verifica\255\harness_images.cpp writes for the real Image_load.cpp and
// Image_init.cpp (the format and the pixel patterns are in the header of the driver).

{$Q-}
{$R-}

interface

uses
  System.Classes,
  System.SysUtils,
  DelphiDoom.D3Backend.Types,
  DelphiDoom.D3Backend.Image.Types,
  DelphiDoom.D3Backend.GlDevice.Intf,
  DelphiDoom.D3Backend.GlState.Intf,
  DelphiDoom.D3Backend.Settings.Intf,
  DelphiDoom.D3Backend.ImageSettings,
  DelphiDoom.D3Backend.GlDriverAnswers,
  DelphiDoom.D3Backend.ImageGenerators,
  DelphiDoom.D3Backend.GlImage,
  DelphiDoom.Tests.D3Backend.FakeRecorder;

type
  /// <summary>
  ///   The scenario runner: one GL state and one table of images (ids 0..63) for the whole scenario; the state is made
  ///   at the first command that needs it (the units of a config after it are refused)
  /// </summary>
  TTestD3ImagesScenario = class
  strict private
    FOutput: TStrings;
    FRecorder: TTestD3BackendRecorder;
    FRecorderReference: IInterface;
    FAnswers: TD3GlDriverAnswers;
    FAnswersReference: IInterface;
    FSettings: TD3ImageSettings;
    FSettingsReference: IInterface;
    FBackendSettings: ID3BackendSettings;
    FGlConfig: TD3GlConfig;
    FConfig: TD3ImageConfig;
    FDevice: ID3GlDevice;
    FState: ID3GlState;
    FGenerators: TD3ImageGenerators;
    FImages: array[0..63] of TD3GlImage;
    FImageReferences: array[0..63] of IInterface;
    FSeed: Cardinal;
    FLowResFullscreenFx: Boolean;
    function GetState: ID3GlState;
    function Image(const AText: string): TD3GlImage;
    function NextByte: Byte;
    function Pattern(const AName: string; const ACount: Integer): TBytes;
    procedure Configure(const AArguments: TArray<string>);
    procedure SetCVar(const AName, AValue: string);
    procedure Dump(const AId: string);
    procedure Run(const ACommand: string; const AArguments: TArray<string>);
    procedure Flush;
    class function Number(const AText: string): Integer; static;
  public
    /// <summary>The lines go to AOutput, which the caller owns</summary>
    constructor Create(const AOutput: TStrings);
    destructor Destroy; override;
    /// <summary>Runs every command of the scenario</summary>
    procedure Execute(const AScenario: TStrings);
  end;

implementation

uses
  DelphiDoom.Decl.Material.Types,
  DelphiDoom.D3Backend.Settings,
  DelphiDoom.D3Backend.GlState,
  DelphiDoom.D3Backend.RecordingGlDevice,
  DelphiDoom.Tests.D3Backend.LineLog;

const
  SUnknownCommand = 'comando sconosciuto: %s';
  SUnknownPattern = 'motivo sconosciuto: %s';
  SNoImage = 'nessuna immagine %s';
  SLateUnits = 'le unita'' vanno date prima del primo comando che usa lo stato';

{ TTestD3ImagesScenario }

constructor TTestD3ImagesScenario.Create(const AOutput: TStrings);
begin
  inherited Create;
  FOutput := AOutput;
  FRecorder := TTestD3BackendRecorder.Create;
  FRecorderReference := FRecorder;
  FAnswers := TD3GlDriverAnswers.Create;
  FAnswersReference := FAnswers;
  FSettings := TD3ImageSettings.Create;
  FSettingsReference := FSettings;
  FBackendSettings := TD3BackendSettings.Create;
  // the glConfig of the driver before a config command
  FGlConfig := TD3GlConfig.Make(640, 480, 8, 16);
  FConfig := TD3ImageConfig.Make;
  FDevice := TD3RecordingGlDevice.Create(FRecorder, FAnswers);
  FGenerators := TD3ImageGenerators.Create(FDevice, FSettings, FConfig);
end;

destructor TTestD3ImagesScenario.Destroy;
var
  LIndex: Integer;
begin
  for LIndex := 0 to High(FImageReferences) do
    FImageReferences[LIndex] := nil;
  FGenerators.Free;
  inherited Destroy;
end;

class function TTestD3ImagesScenario.Number(const AText: string): Integer;
var
  LText: string;
begin
  LText := Trim(AText);
  if LText.StartsWith('0x', True) then
    LText := '$' + LText.Substring(2);
  Result := Integer(StrToInt64(LText));
end;

function TTestD3ImagesScenario.GetState: ID3GlState;
begin
  if not Assigned(FState) then
    FState := TD3GlState.Create(FDevice, FBackendSettings, TTestD3BackendLineLog.Create(FRecorder.Lines), FGlConfig);
  Result := FState;
end;

function TTestD3ImagesScenario.Image(const AText: string): TD3GlImage;
begin
  Result := FImages[Number(AText)];
  if not Assigned(Result) then
    raise Exception.CreateFmt(SNoImage, [AText]);
end;

function TTestD3ImagesScenario.NextByte: Byte;
begin
  // the generator of the driver: s = s * 1103515245 + 12345, the byte (s >> 16) & 255
  FSeed := FSeed * 1103515245 + 12345;
  Result := Byte((FSeed shr 16) and $FF);
end;

function TTestD3ImagesScenario.Pattern(const AName: string; const ACount: Integer): TBytes;
var
  LIndex, LAt: Integer;
begin
  SetLength(Result, ACount * 4);
  for LIndex := 0 to ACount - 1 do
  begin
    LAt := LIndex * 4;
    if AName = 'random' then
    begin
      Result[LAt] := NextByte;
      Result[LAt + 1] := NextByte;
      Result[LAt + 2] := NextByte;
      Result[LAt + 3] := NextByte;
    end
    else if AName = 'opaque' then
    begin
      Result[LAt] := NextByte;
      Result[LAt + 1] := NextByte;
      Result[LAt + 2] := NextByte;
      Result[LAt + 3] := 255;
    end
    else if AName = 'zeroalpha' then
    begin
      Result[LAt] := NextByte;
      Result[LAt + 1] := NextByte;
      Result[LAt + 2] := NextByte;
      Result[LAt + 3] := 0;
    end
    else if AName = 'gray' then
    begin
      Result[LAt] := NextByte;
      Result[LAt + 1] := Result[LAt];
      Result[LAt + 2] := Result[LAt];
      Result[LAt + 3] := 255;
    end
    else if AName = 'grayalpha' then
    begin
      Result[LAt] := NextByte;
      Result[LAt + 1] := Result[LAt];
      Result[LAt + 2] := Result[LAt];
      Result[LAt + 3] := NextByte;
    end
    else if AName = 'intensity' then
    begin
      Result[LAt] := NextByte;
      Result[LAt + 1] := Result[LAt];
      Result[LAt + 2] := Result[LAt];
      Result[LAt + 3] := Result[LAt];
    end
    else if AName = 'mono' then
    begin
      Result[LAt] := NextByte;
      Result[LAt + 1] := Result[LAt] xor (NextByte and 7);
      Result[LAt + 2] := Result[LAt] xor (NextByte and 15);
      Result[LAt + 3] := 255;
    end
    else if AName = 'flat' then
    begin
      Result[LAt] := 128;
      Result[LAt + 1] := 128;
      Result[LAt + 2] := 128;
      Result[LAt + 3] := 255;
    end
    else
      raise Exception.CreateFmt(SUnknownPattern, [AName]);
  end;
end;

procedure TTestD3ImagesScenario.Configure(const AArguments: TArray<string>);
var
  LPair, LKey: string;
  LValue, LIndex: Integer;
begin
  for LPair in AArguments do
  begin
    LKey := LPair.Substring(0, LPair.IndexOf('='));
    LValue := Number(LPair.Substring(LPair.IndexOf('=') + 1));
    if LKey = 'initialized' then
      FConfig.IsInitialized := LValue <> 0
    else if LKey = 'maxsize' then
      FConfig.MaxTextureSize := LValue
    else if LKey = 'compression' then
      FConfig.TextureCompressionAvailable := LValue <> 0
    else if LKey = 'palette' then
      FConfig.SharedTexturePaletteAvailable := LValue <> 0
    else if LKey = 'aniso' then
      FConfig.AnisotropicAvailable := LValue <> 0
    else if LKey = 'lodbias' then
      FConfig.TextureLodBiasAvailable := LValue <> 0
    else if LKey = 'cubemap' then
      FConfig.CubeMapAvailable := LValue <> 0
    else if (LKey = 'units') or (LKey = 'imageunits') then
    begin
      if Assigned(FState) then
        raise Exception.Create(SLateUnits);
      if LKey = 'units' then
        FGlConfig.MaxTextureUnits := LValue
      else
        FGlConfig.MaxTextureImageUnits := LValue;
    end;
  end;
  // glConfig is a global of the original: every image and the generators see the change
  FGenerators.SetConfig(FConfig);
  for LIndex := 0 to High(FImages) do
    if Assigned(FImages[LIndex]) then
      FImages[LIndex].SetConfig(FConfig);
end;

procedure TTestD3ImagesScenario.SetCVar(const AName, AValue: string);
var
  LFloat: Single;
  LInteger: Integer;
begin
  // the driver: atof for the cvars, strtol (0x allowed) for the filters
  if AValue.StartsWith('0x', True) then
  begin
    LInteger := Number(AValue);
    LFloat := 0;
  end
  else
  begin
    LFloat := StrToFloat(AValue, TFormatSettings.Invariant);
    LInteger := Trunc(LFloat);
  end;
  if AName = 'usecompression' then
    FSettings.SetUseCompression(LInteger <> 0)
  else if AName = 'normalcompression' then
    FSettings.SetUseNormalCompression(LInteger)
  else if AName = 'allformats' then
    FSettings.SetUseAllFormats(LInteger <> 0)
  else if AName = 'downsize' then
    FSettings.SetDownSize(LInteger, FSettings.DownSizeLimit)
  else if AName = 'downsizelimit' then
    FSettings.SetDownSize(FSettings.DownSize, LInteger)
  else if AName = 'downsizespecular' then
    FSettings.SetDownSizeSpecular(LInteger, FSettings.DownSizeSpecularLimit)
  else if AName = 'downsizespecularlimit' then
    FSettings.SetDownSizeSpecular(FSettings.DownSizeSpecular, LInteger)
  else if AName = 'downsizebump' then
    FSettings.SetDownSizeBump(LInteger, FSettings.DownSizeBumpLimit)
  else if AName = 'downsizebumplimit' then
    FSettings.SetDownSizeBump(FSettings.DownSizeBump, LInteger)
  else if AName = 'forcedownsize' then
    FSettings.SetForceDownSize(LInteger <> 0)
  else if AName = 'colormips' then
    FSettings.SetColorMipLevels(LInteger <> 0)
  else if AName = 'minfilter' then
    FSettings.SetTextureFilters(LInteger, FSettings.TextureMaxFilter)
  else if AName = 'maxfilter' then
    FSettings.SetTextureFilters(FSettings.TextureMinFilter, LInteger)
  else if AName = 'anisotropy' then
    FSettings.SetAnisotropyAndLodBias(LFloat, FSettings.TextureLodBias)
  else if AName = 'lodbias' then
    FSettings.SetAnisotropyAndLodBias(FSettings.TextureAnisotropy, LFloat)
  else if AName = 'ignoreerrors' then
    FSettings.SetIgnoreGlErrors(LInteger <> 0)
  else if AName = 'developer' then
    FSettings.SetDeveloper(LInteger <> 0)
  else if AName = 'lowresfx' then
    FLowResFullscreenFx := LInteger <> 0
  else
    raise Exception.CreateFmt(SUnknownCommand, ['cvar ' + AName]);
end;

procedure TTestD3ImagesScenario.Dump(const AId: string);
var
  LImage: TD3GlImage;
begin
  LImage := Image(AId);
  FRecorder.Lines.Add(Format('IMAGE %d texnum=%u type=%d format=%d mono=%d upload=%dx%d defaulted=%d filter=%d ' +
    'repeat=%d depth=%d', [Number(AId), LImage.Texture, Ord(LImage.TextureType), Integer(LImage.InternalFormat),
    Ord(LImage.Monochrome), LImage.UploadWidth, LImage.UploadHeight, Ord(LImage.Defaulted), Ord(LImage.Filter),
    Ord(LImage.RepeatMode), Ord(LImage.Depth)]));
end;

procedure TTestD3ImagesScenario.Run(const ACommand: string; const AArguments: TArray<string>);
var
  LId: Integer;
  LWidth, LHeight, LSize, LFace: Integer;
  LFaces: array[0..5] of TBytes;
begin
  if ACommand = 'config' then
    Configure(AArguments)
  else if ACommand = 'cvar' then
    SetCVar(AArguments[0], AArguments[1])
  else if ACommand = 'answer' then
    FAnswers.QueueError(Cardinal(Number(AArguments[1])))
  else if ACommand = 'image' then
  begin
    LId := Number(AArguments[0]);
    FImages[LId] := TD3GlImage.Create(FDevice, GetState, FSettings, TTestD3BackendLineLog.Create(FRecorder.Lines),
      FConfig, AnsiString(AArguments[1]), FGenerators.ByName(AnsiString(AArguments[1])));
    FImageReferences[LId] := FImages[LId];
  end
  else if ACommand = 'generate' then
  begin
    LWidth := Number(AArguments[1]);
    LHeight := Number(AArguments[2]);
    FSeed := Cardinal(StrToInt64(AArguments[8]));
    Image(AArguments[0]).GenerateImage(Pattern(AArguments[7], LWidth * LHeight), LWidth, LHeight,
      TMaterialTextureFilter(Number(AArguments[3])), Number(AArguments[4]) <> 0,
      TMaterialTextureRepeat(Number(AArguments[5])), TMaterialTextureDepth(Number(AArguments[6])));
  end
  else if ACommand = 'cube' then
  begin
    LSize := Number(AArguments[1]);
    FSeed := Cardinal(StrToInt64(AArguments[6]));
    for LFace := 0 to 5 do
      LFaces[LFace] := Pattern(AArguments[5], LSize * LSize);
    Image(AArguments[0]).GenerateCubeImage(LFaces, LSize, TMaterialTextureFilter(Number(AArguments[2])),
      Number(AArguments[3]) <> 0, TMaterialTextureDepth(Number(AArguments[4])));
  end
  else if ACommand = 'copy' then
    // slice 8: idImage::CopyFramebuffer with g_lowresFullscreenFX of the scenario
    Image(AArguments[0]).CopyFramebuffer(Number(AArguments[1]), Number(AArguments[2]), Number(AArguments[3]),
      Number(AArguments[4]), Number(AArguments[5]) <> 0, FLowResFullscreenFx)
  else if ACommand = 'scratch' then
  begin
    // slice 8: idImage::UploadScratch
    LWidth := Number(AArguments[1]);
    LHeight := Number(AArguments[2]);
    FSeed := Cardinal(StrToInt64(AArguments[4]));
    Image(AArguments[0]).UploadScratch(Pattern(AArguments[3], LWidth * LHeight), LWidth, LHeight);
  end
  else if ACommand = 'default' then
    Image(AArguments[0]).MakeDefault
  else if ACommand = 'bind' then
    Image(AArguments[0]).Bind
  else if ACommand = 'purge' then
    Image(AArguments[0]).PurgeImage
  else if ACommand = 'tmu' then
    GetState.SelectTexture(Number(AArguments[0]))
  else if ACommand = 'dump' then
    Dump(AArguments[0])
  else
    raise Exception.CreateFmt(SUnknownCommand, [ACommand]);
end;

procedure TTestD3ImagesScenario.Flush;
begin
  FOutput.AddStrings(FRecorder.Lines);
  FRecorder.Lines.Clear;
end;

procedure TTestD3ImagesScenario.Execute(const AScenario: TStrings);
var
  LLine, LText: string;
  LParts: TArray<string>;
begin
  for LLine in AScenario do
  begin
    LText := Trim(LLine);
    if (LText = '') or LText.StartsWith('#') then
      Continue;
    FOutput.Add('> ' + LText);
    LParts := LText.Split([' '], TStringSplitOptions.ExcludeEmpty);
    try
      Run(LParts[0], Copy(LParts, 1, MaxInt));
      Flush;
    except
      on LError: ED3BackendException do
      begin
        // common->Error of the driver: the calls made before the error, then its text
        Flush;
        FOutput.Add('ERROR ' + LError.Message);
      end;
    end;
  end;
end;

end.
