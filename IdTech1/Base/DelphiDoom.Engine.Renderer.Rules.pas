{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the rules of the renderer shared by the games          }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Renderer.Rules;

{$I Doom32.inc}

interface

uses
  // first: d_delphi declares PByteArray too, and the last unit wins
  System.SysUtils,
  d_delphi,
  d_player,
  w_wad,
  DelphiDoom.TextureDefs.Intf,
  DelphiDoom.Palette.Intf,
  DelphiDoom.Engine.Renderer.Rules.Intf,
  DelphiDoom.Engine.Renderer.RuleSteps.Intf;

type
  /// <summary>
  ///   What most of the games do: every game derives from it and overrides only what it has of its own.
  ///   The colormaps are left to the two families (with and without the custom colormaps)
  /// </summary>
  TRendererBaseRules = class abstract(TInterfacedObject, IRendererGameRules)
  strict private
    FRendererSteps: IEngineRendererRuleSteps;
  strict protected
    /// <summary>What the rules ask the renderer of the program (issue #252)</summary>
    property RendererSteps: IEngineRendererRuleSteps read FRendererSteps;
  public
    /// <summary>ARendererSteps is the part that depends on the renderer: EArgumentNilException if nil</summary>
    constructor Create(const ARendererSteps: IEngineRendererRuleSteps);
    /// <summary>A warning, and NULLA0 instead of the patch</summary>
    procedure ReportMissingPatch(const APatchName: string; var APatchLump: Integer); virtual;
    /// <summary>ADefault</summary>
    function SelectTextureLoader(const ADefault, ATeaser: ITextureDefsLoader): ITextureDefsLoader; virtual;
    /// <summary>FOGMAP</summary>
    function FindFogMapLump: Integer; virtual;
    /// <summary>Nothing</summary>
    procedure ColormapLoaded(const ALump: Integer); virtual;
    /// <summary>See IRendererGameRules</summary>
    procedure StoreBaseColormaps(const ABytes: Pointer; const ALength: Integer); virtual; abstract;
    /// <summary>Nothing</summary>
    procedure BuildInverseColormap(const APreparer: IColormapPreparer; const AColormap: TArray<Byte>;
      const AColors: TArray<Cardinal>); virtual;
    /// <summary>Nothing</summary>
    procedure InitFuzzTable; virtual;
    /// <summary>False</summary>
    function IsColormapName(const AName: string): Boolean; virtual;
    /// <summary>Nothing</summary>
    procedure ColormapSideName(const ASide: SmallInt; var AName: char8_t); virtual;
    /// <summary>None</summary>
    function AnimatedFlats: TArray<Integer>; virtual;
    /// <summary>The sky</summary>
    function ExtraTextures: TArray<Integer>; virtual;
    /// <summary>See IRendererGameRules</summary>
    function BaseColormaps: PByteArray; virtual; abstract;
    /// <summary>See IRendererGameRules</summary>
    function BaseZLight: Pointer; virtual; abstract;
    /// <summary>See IRendererGameRules</summary>
    function BaseScaleLight: Pointer; virtual; abstract;
    /// <summary>See IRendererGameRules</summary>
    procedure ViewHeights(out AFullViewHeight, ABlockBase, ABlockDivisor: Integer); virtual; abstract;
    /// <summary>No command</summary>
    procedure AddFuzzCommand; virtual;
    /// <summary>Nothing: no command changes the effect</summary>
    procedure FuzzEffectChanged; virtual;
    /// <summary>IEngineRendererRuleSteps.BlankBehindChaseCamera</summary>
    procedure BlankBehindChaseCamera;
    /// <summary>Nothing</summary>
    procedure ApplyQuake(const APlayer: Pplayer_t); virtual;
    /// <summary>Nothing</summary>
    procedure SetupSkyTop(const APlayer: Pplayer_t); virtual;
    /// <summary>Nothing</summary>
    procedure SetupSectorColormap(const APlayer: Pplayer_t); virtual;
    /// <summary>See IRendererGameRules</summary>
    function FixedColormapBase: PByteArray; virtual; abstract;
    /// <summary>Nothing</summary>
    procedure InitCustomColormaps; virtual;
    /// <summary>Nothing</summary>
    procedure ShutDownCustomColormaps; virtual;
    /// <summary>Nothing</summary>
    procedure RecalcColormaps; virtual;
  end;

implementation

uses
  i_system,
  r_sky;

{ TRendererBaseRules }

constructor TRendererBaseRules.Create(const ARendererSteps: IEngineRendererRuleSteps);
begin
  inherited Create;
  if not Assigned(ARendererSteps) then
    raise EArgumentNilException.Create('ARendererSteps');
  FRendererSteps := ARendererSteps;
end;

procedure TRendererBaseRules.ReportMissingPatch(const APatchName: string; var APatchLump: Integer);
begin
  I_Warning('R_InitTextures(): Can not find patch "%s"'#13#10, [APatchName]);
  APatchLump := TWadRoutines.W_CheckNumForName('NULLA0');
end;

function TRendererBaseRules.SelectTextureLoader(const ADefault, ATeaser: ITextureDefsLoader): ITextureDefsLoader;
begin
  Result := ADefault;
end;

function TRendererBaseRules.FindFogMapLump: Integer;
begin
  Result := TWadRoutines.W_GetNumForName('FOGMAP');
end;

procedure TRendererBaseRules.ColormapLoaded(const ALump: Integer);
begin
end;

procedure TRendererBaseRules.BuildInverseColormap(const APreparer: IColormapPreparer; const AColormap: TArray<Byte>;
  const AColors: TArray<Cardinal>);
begin
end;

procedure TRendererBaseRules.InitFuzzTable;
begin
end;

function TRendererBaseRules.IsColormapName(const AName: string): Boolean;
begin
  Result := False;
end;

procedure TRendererBaseRules.ColormapSideName(const ASide: SmallInt; var AName: char8_t);
begin
end;

function TRendererBaseRules.AnimatedFlats: TArray<Integer>;
begin
  Result := nil;
end;

function TRendererBaseRules.ExtraTextures: TArray<Integer>;
begin
  SetLength(Result, 1);
  Result[0] := TRendererSky.skytexture;
end;

procedure TRendererBaseRules.AddFuzzCommand;
begin
end;

procedure TRendererBaseRules.FuzzEffectChanged;
begin
end;

procedure TRendererBaseRules.BlankBehindChaseCamera;
begin
  FRendererSteps.BlankBehindChaseCamera;
end;

procedure TRendererBaseRules.ApplyQuake(const APlayer: Pplayer_t);
begin
end;

procedure TRendererBaseRules.SetupSkyTop(const APlayer: Pplayer_t);
begin
end;

procedure TRendererBaseRules.SetupSectorColormap(const APlayer: Pplayer_t);
begin
end;

procedure TRendererBaseRules.InitCustomColormaps;
begin
end;

procedure TRendererBaseRules.ShutDownCustomColormaps;
begin
end;

procedure TRendererBaseRules.RecalcColormaps;
begin
end;

end.
