{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the runner of the scenarios of    }
{  the mega textures                                                           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.MegaTextureScenario;

{$I DelphiDoom.D3Backend.inc}

// The grammar of Tests\Data\D3Backend\megatexture\scenarios\*.scn (one command per line, '#' starts a comment):
//   file <path> <tileSize> <tilesWide> <tilesHigh> <tiles> <seed>   a synthetic .mega (TTestD3FakeMegaTextureFiles)
//   init <fileBase>                                                 InitFromMegaFile: "init <base> ok <levels>" and
//                                                                   the levels, or "init <base> failed"
//   cvar <name> <integer>                                           r_showMegaTexture, r_showMegaTextureLabels,
//                                                                   r_skipMegaTexture, r_terrainScale
//   mapping <x y z s t>...                                          SetMappingForSurface of the vertices
//   bind <x> <y> <z>                                                BindForViewOrigin, then the origin and the levels
//   unbind                                                          Unbind
// A float is a decimal number or #xxxxxxxx (its bits). harness_megatexture.cpp reads the same files.

interface

uses
  System.Classes,
  DelphiDoom.Logging.Intf,
  DelphiDoom.D3Backend.MegaTexture.Intf,
  DelphiDoom.D3Backend.MegaTextureLoader.Intf,
  DelphiDoom.D3Backend.MegaTextureSettings,
  DelphiDoom.Tests.D3Backend.FakeMegaTextureFiles;

type
  /// <summary>Runs a scenario of the mega textures and writes the lines of the harness</summary>
  TTestD3MegaTextureScenario = class
  strict private
    FLines: TStrings;
    FFiles: TTestD3FakeMegaTextureFiles;
    FFilesReference: IInterface;
    FSettings: TD3MegaTextureSettings;
    FSettingsReference: IInterface;
    FLoader: ID3MegaTextureLoader;
    FCurrent: ID3MegaTexture;
    class function ParseFloat(const AText: string): Single; static;
    procedure WriteLevels;
    procedure Execute(const AWords: TArray<string>);
  public
    /// <summary>The lines go to ALines (not owned); ALog receives the messages of the loader</summary>
    constructor Create(const ALines: TStrings; const ALog: ILog);
    destructor Destroy; override;
    /// <summary>Runs every line of the scenario</summary>
    procedure Run(const AScenario: TStrings);
  end;

implementation

uses
  System.SysUtils,
  DelphiDoom.IdLib.Math.Vec3,
  DelphiDoom.D3Backend.View.Types,
  DelphiDoom.D3Backend.MegaTexture.Types,
  DelphiDoom.D3Backend.MegaTextureLoader,
  DelphiDoom.Tests.D3Backend.FakeMegaTextureGl,
  DelphiDoom.Tests.D3Backend.FakeMegaTextureImages;

const
  VERTEX_FLOATS = 5;

resourcestring
  SScenarioUnknown = 'Unknown command of a mega texture scenario: %s';
  SScenarioNoMega = 'The command %s needs a mega texture made by init';
  SScenarioBadVertices = 'mapping needs groups of 5 floats';

{ TTestD3MegaTextureScenario }

constructor TTestD3MegaTextureScenario.Create(const ALines: TStrings; const ALog: ILog);
begin
  inherited Create;
  FLines := ALines;
  FFiles := TTestD3FakeMegaTextureFiles.Create;
  FFilesReference := FFiles;
  FSettings := TD3MegaTextureSettings.Create;
  FSettingsReference := FSettings;
  FLoader := TD3MegaTextureLoader.Create(FFiles, TTestD3FakeMegaTextureImages.Create(ALines),
    TTestD3FakeMegaTextureGl.Create(ALines), FSettings, ALog);
end;

destructor TTestD3MegaTextureScenario.Destroy;
begin
  FCurrent := nil;
  FLoader := nil;
  FSettingsReference := nil;
  FFilesReference := nil;
  inherited Destroy;
end;

class function TTestD3MegaTextureScenario.ParseFloat(const AText: string): Single;
var
  LBits: Cardinal;
begin
  if (AText <> '') and (AText[1] = '#') then
  begin
    LBits := Cardinal(StrToInt64('$' + Copy(AText, 2, MaxInt)));
    Move(LBits, Result, SizeOf(Result));
  end
  else
    Result := StrToFloat(AText, TFormatSettings.Invariant);
end;

procedure TTestD3MegaTextureScenario.WriteLevels;
var
  LIndex: Integer;
  LInfo: TD3MegaTextureLevelInfo;
begin
  for LIndex := 0 to FCurrent.NumLevels - 1 do
  begin
    LInfo := FCurrent.LevelInfo(LIndex);
    FLines.Add(Format('level %d %d %d %d %s %s %s %s', [LIndex, LInfo.TileOffset, LInfo.TilesWide, LInfo.TilesHigh,
      TTestD3FakeMegaTextureGl.FloatBits(LInfo.Parms[0]), TTestD3FakeMegaTextureGl.FloatBits(LInfo.Parms[1]),
      TTestD3FakeMegaTextureGl.FloatBits(LInfo.Parms[2]), TTestD3FakeMegaTextureGl.FloatBits(LInfo.Parms[3])]));
  end;
end;

procedure TTestD3MegaTextureScenario.Execute(const AWords: TArray<string>);
var
  LCommand: string;
  LVertices: TArray<TD3DrawVert>;
  LIndex: Integer;
  LMapping: TD3MegaTextureMapping;
  LOrigin: TIdVec3;
begin
  LCommand := AWords[0];
  if LCommand = 'file' then
    FFiles.Add(AnsiString(AWords[1]), TTestD3FakeMegaTextureFiles.MakeFile(StrToInt(AWords[2]), StrToInt(AWords[3]),
      StrToInt(AWords[4]), StrToInt(AWords[5]), StrToInt(AWords[6])))
  else if LCommand = 'init' then
  begin
    FCurrent := FLoader.Load(AnsiString(AWords[1]));
    if Assigned(FCurrent) then
    begin
      FLines.Add(Format('init %s ok %d', [AWords[1], FCurrent.NumLevels]));
      WriteLevels;
    end
    else
      FLines.Add(Format('init %s failed', [AWords[1]]));
  end
  else if LCommand = 'cvar' then
  begin
    if AWords[1] = 'r_showMegaTexture' then
      FSettings.SetShowMegaTexture(StrToInt(AWords[2]) <> 0)
    else if AWords[1] = 'r_showMegaTextureLabels' then
      FSettings.SetShowMegaTextureLabels(StrToInt(AWords[2]) <> 0)
    else if AWords[1] = 'r_skipMegaTexture' then
      FSettings.SetSkipMegaTexture(StrToInt(AWords[2]))
    else if AWords[1] = 'r_terrainScale' then
      FSettings.SetTerrainScale(StrToInt(AWords[2]))
    else
      raise EArgumentException.CreateFmt(SScenarioUnknown, [AWords[1]]);
  end
  else if LCommand = 'mapping' then
  begin
    if not Assigned(FCurrent) then
      raise EArgumentException.CreateFmt(SScenarioNoMega, [LCommand]);
    if (Length(AWords) - 1) mod VERTEX_FLOATS <> 0 then
      raise EArgumentException.Create(SScenarioBadVertices);
    SetLength(LVertices, (Length(AWords) - 1) div VERTEX_FLOATS);
    for LIndex := 0 to High(LVertices) do
    begin
      LVertices[LIndex] := Default(TD3DrawVert);
      LVertices[LIndex].Xyz[0] := ParseFloat(AWords[1 + LIndex * VERTEX_FLOATS]);
      LVertices[LIndex].Xyz[1] := ParseFloat(AWords[2 + LIndex * VERTEX_FLOATS]);
      LVertices[LIndex].Xyz[2] := ParseFloat(AWords[3 + LIndex * VERTEX_FLOATS]);
      LVertices[LIndex].St[0] := ParseFloat(AWords[4 + LIndex * VERTEX_FLOATS]);
      LVertices[LIndex].St[1] := ParseFloat(AWords[5 + LIndex * VERTEX_FLOATS]);
    end;
    if Length(LVertices) > 0 then
      FCurrent.SetMappingForSurface(@LVertices[0], Length(LVertices))
    else
      FCurrent.SetMappingForSurface(nil, 0);
    LMapping := FCurrent.Mapping;
    FLines.Add(Format('mapping %s %s %s %s %s %s %s %s', [TTestD3FakeMegaTextureGl.FloatBits(LMapping[0, 0]),
      TTestD3FakeMegaTextureGl.FloatBits(LMapping[0, 1]), TTestD3FakeMegaTextureGl.FloatBits(LMapping[0, 2]),
      TTestD3FakeMegaTextureGl.FloatBits(LMapping[0, 3]), TTestD3FakeMegaTextureGl.FloatBits(LMapping[1, 0]),
      TTestD3FakeMegaTextureGl.FloatBits(LMapping[1, 1]), TTestD3FakeMegaTextureGl.FloatBits(LMapping[1, 2]),
      TTestD3FakeMegaTextureGl.FloatBits(LMapping[1, 3])]));
  end
  else if LCommand = 'bind' then
  begin
    if not Assigned(FCurrent) then
      raise EArgumentException.CreateFmt(SScenarioNoMega, [LCommand]);
    FCurrent.BindForViewOrigin(TIdVec3.Create(ParseFloat(AWords[1]), ParseFloat(AWords[2]), ParseFloat(AWords[3])));
    LOrigin := FCurrent.ViewOrigin;
    FLines.Add(Format('origin %s %s %s', [TTestD3FakeMegaTextureGl.FloatBits(LOrigin.X),
      TTestD3FakeMegaTextureGl.FloatBits(LOrigin.Y), TTestD3FakeMegaTextureGl.FloatBits(LOrigin.Z)]));
    WriteLevels;
  end
  else if LCommand = 'unbind' then
  begin
    if not Assigned(FCurrent) then
      raise EArgumentException.CreateFmt(SScenarioNoMega, [LCommand]);
    FCurrent.Unbind;
  end
  else
    raise EArgumentException.CreateFmt(SScenarioUnknown, [LCommand]);
end;

procedure TTestD3MegaTextureScenario.Run(const AScenario: TStrings);
var
  LLine: string;
  LWords: TArray<string>;
begin
  for LLine in AScenario do
  begin
    LWords := Trim(LLine).Split([' ', #9], TStringSplitOptions.ExcludeEmpty);
    if (Length(LWords) = 0) or LWords[0].StartsWith('#') then
      Continue;
    Execute(LWords);
  end;
end;

end.
