{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III renderer library - R_SetColorMappings    }
{                                                                              }
{  The golden (Tests\Data\Q3Render\colormap.golden.txt) is written by the     }
{  real R_SetColorMappings of renderer\tr_image.c, compiled with bcc32c        }
{  (Tools\Verifica\254\build-colormap.sh).                                     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Q3Render.ColorMappings;
{$I DelphiDoom.Q3Render.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.Q3Render.Texture.ColorMappings;

type
  [TestFixture]
  [Category('Q3Render')]
  TTestQ3ColorMappings = class
  strict private
    class function Golden: TArray<string>; static;
    class function TableHex(const ATable: TQ3ColorTable): string; static;
    class function SingleOf(const AHex: string): Single; static;
    class function HexOf(AValue: Single): string; static;
  public
    [Test]
    procedure DovrebbeDareGliOverbrightDelCVero;
    [Test]
    procedure DovrebbeDareLeTabelleELeCvarDelCVero;
    [Test]
    procedure UnaFinestraDovrebbeAvereTabelleSenzaShiftENessunaRampa;
    [Test]
    procedure LightScaleDovrebbeUsareLeTabelleDiRSetColorMappings;
  end;

implementation

uses
  System.SysUtils, System.Classes, DelphiDoom.Q3Render.Types, DelphiDoom.Q3Render.Texture.Types,
  DelphiDoom.Q3Render.Texture.Processor, DelphiDoom.Tests.Shared.Files;

class function TTestQ3ColorMappings.Golden: TArray<string>;
var
  LLines: TStringList;
begin
  LLines := TTestFiles.Lines(TTestFiles.FindFileUp('Tests\Data\Q3Render\colormap.golden.txt'));
  try
    Result := LLines.ToStringArray;
  finally
    LLines.Free;
  end;
end;

class function TTestQ3ColorMappings.TableHex(const ATable: TQ3ColorTable): string;
var
  LValue: Integer;
  LBuilder: TStringBuilder;
begin
  LBuilder := TStringBuilder.Create;
  try
    for LValue := 0 to High(Byte) do
      LBuilder.Append(LowerCase(IntToHex(ATable[LValue], 2)));
    Result := LBuilder.ToString;
  finally
    LBuilder.Free;
  end;
end;

class function TTestQ3ColorMappings.SingleOf(const AHex: string): Single;
var
  LBits: Cardinal;
begin
  LBits := Cardinal(StrToInt64('$' + AHex));
  Move(LBits, Result, SizeOf(Result));
end;

class function TTestQ3ColorMappings.HexOf(AValue: Single): string;
var
  LBits: Cardinal;
begin
  Move(AValue, LBits, SizeOf(LBits));
  Result := LowerCase(IntToHex(LBits, 8));
end;

procedure TTestQ3ColorMappings.DovrebbeDareGliOverbrightDelCVero;
var
  LLine: string;
  LParts: TArray<string>;
  LInput: TQ3ColorMappingsInput;
  LResult: TQ3ColorMappingsResult;
  LCount: Integer;
begin
  LCount := 0;
  for LLine in Golden do
  begin
    // bits <r_overBrightBits> <ramp> <fullscreen> <colorBits> -> <bits> <identityLight> <byte> ramp <0|1>
    LParts := LLine.Split([' ']);
    if (Length(LParts) < 11) or (LParts[0] <> 'bits') then
      Continue;
    LInput := TQ3ColorMappingsInput.Defaults;
    LInput.OverBrightBits := StrToInt(LParts[1]);
    LInput.DeviceSupportsGamma := LParts[2] = '1';
    LInput.Fullscreen := LParts[3] = '1';
    LInput.ColorBits := StrToInt(LParts[4]);
    LResult := TQ3ColorMappings.Compute(LInput);
    Assert.AreEqual(LParts[6], IntToStr(LResult.OverBrightBits), LLine);
    Assert.AreEqual(LParts[7], HexOf(LResult.IdentityLight), LLine);
    Assert.AreEqual(LParts[8], IntToStr(LResult.IdentityLightByte), LLine);
    Assert.AreEqual(LParts[10] = '1', LResult.SetsRamp, LLine);
    Inc(LCount);
  end;
  Assert.AreEqual(40, LCount, 'righe "bits" del golden');
end;

procedure TTestQ3ColorMappings.DovrebbeDareLeTabelleELeCvarDelCVero;
var
  LLine, LSets: string;
  LParts: TArray<string>;
  LInput: TQ3ColorMappingsInput;
  LResult: TQ3ColorMappingsResult;
  LCount: Integer;
begin
  LCount := 0;
  for LLine in Golden do
  begin
    // table <bits> <gamma> <intensity> -> <gamma> <intensity> sets <...> gamma <hex> intensity <hex>
    LParts := LLine.Split([' ']);
    if (Length(LParts) < 13) or (LParts[0] <> 'table') then
      Continue;
    LInput := TQ3ColorMappingsInput.Defaults;
    LInput.OverBrightBits := StrToInt(LParts[1]);
    LInput.Gamma := SingleOf(LParts[2]);
    LInput.Intensity := SingleOf(LParts[3]);
    LResult := TQ3ColorMappings.Compute(LInput);
    Assert.AreEqual(LParts[5], HexOf(LResult.Gamma), 'r_gamma: ' + LLine);
    Assert.AreEqual(LParts[6], HexOf(LResult.Intensity), 'r_intensity: ' + LLine);
    // the C sets r_intensity first, then r_gamma
    LSets := '';
    if LResult.IntensityReset then
      LSets := 'r_intensity=1';
    if LResult.GammaText <> '' then
    begin
      if LSets <> '' then
        LSets := LSets + ',';
      LSets := LSets + 'r_gamma=' + string(LResult.GammaText);
    end;
    if LSets = '' then
      LSets := '-';
    Assert.AreEqual(LParts[8], LSets, 'Cvar_Set: ' + LLine);
    Assert.AreEqual(LParts[10], TableHex(LResult.GammaTable), 's_gammatable: ' + Copy(LLine, 1, 60));
    Assert.AreEqual(LParts[12], TableHex(LResult.IntensityTable), 's_intensitytable: ' + Copy(LLine, 1, 60));
    Inc(LCount);
  end;
  Assert.AreEqual(135, LCount, 'righe "table" del golden');
end;

procedure TTestQ3ColorMappings.UnaFinestraDovrebbeAvereTabelleSenzaShiftENessunaRampa;
var
  LResult: TQ3ColorMappingsResult;
begin
  LResult := TQ3ColorMappings.Compute(TQ3ColorMappingsInput.Windowed(1, 1));
  Assert.AreEqual(0, LResult.OverBrightBits);
  Assert.AreEqual(255, LResult.IdentityLightByte);
  Assert.IsFalse(LResult.SetsRamp);
  Assert.AreEqual<Integer>(200, LResult.GammaTable[200], 'gamma 1 e nessuno shift: la tabella e'' l''identita''');
  LResult := TQ3ColorMappings.Compute(TQ3ColorMappingsInput.Defaults);
  Assert.AreEqual(1, LResult.OverBrightBits);
  Assert.AreEqual(127, LResult.IdentityLightByte);
  Assert.AreEqual<Integer>(255, LResult.GammaTable[200], 'lo shift di un bit satura');
end;

procedure TTestQ3ColorMappings.LightScaleDovrebbeUsareLeTabelleDiRSetColorMappings;
var
  LImage, LScaled: TQ3RenderImage;
  LResult: TQ3ColorMappingsResult;
  LValue: Integer;
begin
  LImage.Width := 256;
  LImage.Height := 1;
  SetLength(LImage.Pixels, 256 * 4);
  for LValue := 0 to 255 do
  begin
    LImage.Pixels[LValue * 4] := LValue;
    LImage.Pixels[LValue * 4 + 1] := 255 - LValue;
    LImage.Pixels[LValue * 4 + 2] := LValue;
    LImage.Pixels[LValue * 4 + 3] := 77;
  end;
  LResult := TQ3ColorMappings.Compute(TQ3ColorMappingsInput.Windowed(2.2, 1.3));
  LScaled := TQ3TextureProcessor.LightScale(LImage, False, 1, 1.3);
  Assert.AreEqual<Integer>(12, LScaled.Pixels[10 * 4], 'j = 10 * 1.3f troncato dal registro: 12');
  LScaled := TQ3TextureProcessor.LightScale(LImage, False, 2.2, 1.3);
  for LValue := 0 to 255 do
  begin
    // R_LightScaleTexture without a ramp: s_gammatable[s_intensitytable[c]], the alpha stays (before the tables
    // of R_SetColorMappings the intensity was rounded to a float: 10 * 1.3 gave 13, the C 12)
    Assert.AreEqual<Integer>(LResult.GammaTable[LResult.IntensityTable[LValue]], LScaled.Pixels[LValue * 4]);
    Assert.AreEqual<Integer>(LResult.GammaTable[LResult.IntensityTable[255 - LValue]],
      LScaled.Pixels[LValue * 4 + 1]);
    Assert.AreEqual<Integer>(77, LScaled.Pixels[LValue * 4 + 3]);
  end;
end;

end.
