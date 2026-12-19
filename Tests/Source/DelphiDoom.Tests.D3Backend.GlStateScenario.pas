{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the scenarios of the GL state     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.GlStateScenario;

{$I DelphiDoom.D3Backend.inc}

// Runs a scenario of Tests\Data\D3Backend\glstate\scenarios on TD3GlState with the recording device and writes
// the same lines as Tools\Verifica\255\harness_glstate.cpp writes for the real tr_backend.cpp (the format is in
// the header of the driver).

interface

uses
  System.Classes,
  DelphiDoom.D3Backend.Types,
  DelphiDoom.D3Backend.Settings.Intf,
  DelphiDoom.D3Backend.GlState.Intf,
  DelphiDoom.Tests.D3Backend.FakeRecorder,
  DelphiDoom.Tests.D3Backend.FakeLog;

type
  /// <summary>The scenario runner: one TD3GlState for the whole scenario, made at the first command</summary>
  TTestD3GlStateScenario = class
  strict private
    FOutput: TStrings;
    FRecorder: TTestD3BackendRecorder;
    FRecorderReference: IInterface;
    FLog: TTestD3BackendLog;
    FLogReference: IInterface;
    FSettings: ID3BackendSettings;
    FConfig: TD3GlConfig;
    FState: ID3GlState;
    procedure Configure(const AArguments: string);
    function GetState: ID3GlState;
    procedure Dump;
    procedure Run(const ACommand, AArguments: string);
    procedure Flush;
    class function Number(const AText: string): Integer; static;
  public
    /// <summary>The lines go to AOutput, which the caller owns</summary>
    constructor Create(const AOutput: TStrings);
    /// <summary>Runs every command of the scenario</summary>
    procedure Execute(const AScenario: TStrings);
  end;

implementation

uses
  System.SysUtils,
  DelphiDoom.Decl.Material.Types,
  DelphiDoom.D3Backend.Settings,
  DelphiDoom.D3Backend.GlState,
  DelphiDoom.D3Backend.RecordingGlDevice;

const
  SUnknownCommand = 'comando sconosciuto: %s';
  SLateConfig = 'config deve essere il primo comando';

{ TTestD3GlStateScenario }

constructor TTestD3GlStateScenario.Create(const AOutput: TStrings);
begin
  inherited Create;
  FOutput := AOutput;
  FRecorder := TTestD3BackendRecorder.Create;
  FRecorderReference := FRecorder;
  FLog := TTestD3BackendLog.Create;
  FLogReference := FLog;
  FSettings := TD3BackendSettings.Create;
  // the glConfig of the driver before a config command
  FConfig := TD3GlConfig.Make(640, 480, 4, 16);
end;

class function TTestD3GlStateScenario.Number(const AText: string): Integer;
var
  LText: string;
begin
  LText := Trim(AText);
  if LText.StartsWith('0x', True) then
    LText := '$' + LText.Substring(2);
  // strtoul of the driver: 0x80000000 is the negative integer with the same bits
  Result := Integer(StrToInt64(LText));
end;

procedure TTestD3GlStateScenario.Configure(const AArguments: string);
var
  LPair: string;
  LKey: string;
  LValue: Integer;
begin
  if Assigned(FState) then
    raise Exception.Create(SLateConfig);
  for LPair in AArguments.Split([' '], TStringSplitOptions.ExcludeEmpty) do
  begin
    LKey := LPair.Substring(0, LPair.IndexOf('='));
    LValue := Number(LPair.Substring(LPair.IndexOf('=') + 1));
    if LKey = 'units' then
      FConfig.MaxTextureUnits := LValue
    else if LKey = 'imageunits' then
      FConfig.MaxTextureImageUnits := LValue
    else if LKey = 'texture3d' then
      FConfig.Texture3DAvailable := LValue <> 0
    else if LKey = 'cubemap' then
      FConfig.CubeMapAvailable := LValue <> 0
    else if LKey = 'width' then
      FConfig.VidWidth := LValue
    else if LKey = 'height' then
      FConfig.VidHeight := LValue;
  end;
end;

function TTestD3GlStateScenario.GetState: ID3GlState;
begin
  if not Assigned(FState) then
    FState := TD3GlState.Create(TD3RecordingGlDevice.Create(FRecorder), FSettings, FLog, FConfig);
  Result := FState;
end;

procedure TTestD3GlStateScenario.Dump;
var
  LState: ID3GlState;
  LEnvironments: string;
  LUnit: Integer;
begin
  LState := GetState;
  LEnvironments := '';
  for LUnit := 0 to MAX_MULTITEXTURE_UNITS - 1 do
  begin
    if LUnit > 0 then
      LEnvironments := LEnvironments + ',';
    LEnvironments := LEnvironments + IntToStr(LState.TextureEnvironment(LUnit));
  end;
  FOutput.Add(Format('STATE tmu=%d cull=%d bits=%.8X force=%d env=%s', [LState.CurrentTextureUnit,
    Ord(LState.FaceCulling), LState.StateBits, Ord(LState.ForceState), LEnvironments]));
end;

procedure TTestD3GlStateScenario.Run(const ACommand, AArguments: string);
begin
  if ACommand = 'config' then
    Configure(AArguments)
  else if ACommand = 'caching' then
    FSettings.SetUseStateCaching(Number(AArguments) <> 0)
  else if ACommand = 'scissor' then
    FSettings.SetUseScissor(Number(AArguments) <> 0)
  else if ACommand = 'mirror' then
    GetState.SetMirrorView(Number(AArguments) <> 0)
  else if ACommand = 'default' then
    GetState.SetDefaultState
  else if ACommand = 'state' then
    GetState.State(Number(AArguments))
  else if ACommand = 'cull' then
    GetState.Cull(TMaterialCullType(Number(AArguments)))
  else if ACommand = 'tmu' then
    GetState.SelectTexture(Number(AArguments))
  else if ACommand = 'texenv' then
    GetState.TexEnv(Number(AArguments))
  else if ACommand = 'cleardelta' then
    GetState.ClearStateDelta
  else if ACommand = 'invalidatecull' then
    GetState.InvalidateCull
  else if ACommand = 'gl2d' then
    GetState.SetGl2D
  else if ACommand = 'dump' then
    Dump
  else
    raise Exception.CreateFmt(SUnknownCommand, [ACommand]);
end;

procedure TTestD3GlStateScenario.Flush;
var
  LWarning: string;
begin
  FOutput.AddStrings(FRecorder.Lines);
  FRecorder.Lines.Clear;
  for LWarning in FLog.Warnings do
    FOutput.Add('WARNING ' + LWarning);
  FLog.Warnings.Clear;
end;

procedure TTestD3GlStateScenario.Execute(const AScenario: TStrings);
var
  LLine: string;
  LText: string;
  LSpace: Integer;
  LCommand: string;
  LArguments: string;
begin
  for LLine in AScenario do
  begin
    LText := Trim(LLine);
    if (LText = '') or LText.StartsWith('#') then
      Continue;
    FOutput.Add('> ' + LText);
    LSpace := LText.IndexOf(' ');
    if LSpace < 0 then
    begin
      LCommand := LText;
      LArguments := '';
    end
    else
    begin
      LCommand := LText.Substring(0, LSpace);
      LArguments := Trim(LText.Substring(LSpace + 1));
    end;
    try
      Run(LCommand, LArguments);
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
