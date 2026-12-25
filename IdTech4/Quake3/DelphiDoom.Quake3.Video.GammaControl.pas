{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - the gamma ramp of the screen                }
{                                                                              }
{  WG_CheckHardwareGamma, GLimp_SetGamma and WG_RestoreGamma                   }
{  (win32\win_gamma.c). Based on the Quake III Arena GPL Source Code (id       }
{  Software). Copyright (C) 1999-2005 Id Software, Inc. This unit is derived   }
{  from the Quake III Arena source code and is therefore available under the   }
{  GNU General Public License, version 2 or (at your option) any later         }
{  version.                                                                    }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.Video.GammaControl;
{$I DelphiDoom.Quake3.inc}

interface

uses
  System.SysUtils, DelphiDoom.Q3Host.Intf, DelphiDoom.Q3Render.Texture.Types, DelphiDoom.Quake3.Video.Intf;

type
  /// <summary>
  ///   The ramp is read once (a broken one is no ramp, one left by a crash is restored as linear), changed by Apply
  ///   and put back by Restore and by the destructor. Differences from the C: no 3dfx calls and no clamp of Windows
  ///   2000
  /// </summary>
  TQ3GammaControl = class
  strict private
    FHardware: IQ3GammaHardware;
    FPrint: IQ3HostConsole;
    FOld: TQ3GammaRampTable;
    FChecked: Boolean;
    FSupported: Boolean;
    FApplied: Boolean;
    procedure Say(const AText: string);
    procedure Check;
  public
    /// <summary>AHardware may be nil (a screen with no ramp); APrint may be nil</summary>
    constructor Create(const AHardware: IQ3GammaHardware; const APrint: IQ3HostConsole);
    destructor Destroy; override;
    /// <summary>glConfig.deviceSupportsGamma</summary>
    function Supported: Boolean;
    /// <summary>GLimp_SetGamma with the same table for the three colors; nothing without a ramp</summary>
    procedure Apply(const ATable: TQ3ColorTable);
    /// <summary>WG_RestoreGamma: the ramp as it was; nothing if it was not changed</summary>
    procedure Restore;
  end;

implementation

resourcestring
  SBroken = 'WARNING: device has broken gamma support';
  SSuspicious = 'WARNING: suspicious gamma tables, using linear ramp for restoration';
  SFailed = 'SetDeviceGammaRamp failed.';

constructor TQ3GammaControl.Create(const AHardware: IQ3GammaHardware; const APrint: IQ3HostConsole);
begin
  inherited Create;
  FHardware := AHardware;
  FPrint := APrint;
end;

destructor TQ3GammaControl.Destroy;
begin
  Restore;
  inherited Destroy;
end;

procedure TQ3GammaControl.Say(const AText: string);
begin
  if Assigned(FPrint) then
    FPrint.Print(AnsiString(AText + #10));
end;

procedure TQ3GammaControl.Check;
var
  LColor, LIndex: Integer;
begin
  if FChecked then
    Exit;
  FChecked := True;
  FSupported := Assigned(FHardware) and FHardware.GetRamp(FOld);
  if not FSupported then
    Exit;
  for LColor := 0 to 2 do
    if Hi(FOld[LColor, 255]) <= Hi(FOld[LColor, 0]) then
      FSupported := False;
  if not FSupported then
    Say(SBroken);
  if Hi(FOld[0, 181]) = 255 then
  begin
    Say(SSuspicious);
    // the C stops at 254: the last entry stays as it was read
    for LColor := 0 to 2 do
      for LIndex := 0 to 254 do
        FOld[LColor, LIndex] := LIndex shl 8;
  end;
end;

function TQ3GammaControl.Supported: Boolean;
begin
  Check;
  Result := FSupported;
end;

procedure TQ3GammaControl.Apply(const ATable: TQ3ColorTable);
var
  LRamp: TQ3GammaRampTable;
  LColor, LIndex: Integer;
begin
  if not Supported then
    Exit;
  for LColor := 0 to 2 do
  begin
    for LIndex := 0 to 255 do
      LRamp[LColor, LIndex] := (Word(ATable[LIndex]) shl 8) or ATable[LIndex];
    // constantly increasing
    for LIndex := 1 to 255 do
      if LRamp[LColor, LIndex] < LRamp[LColor, LIndex - 1] then
        LRamp[LColor, LIndex] := LRamp[LColor, LIndex - 1];
  end;
  if FHardware.SetRamp(LRamp) then
    FApplied := True
  else
    Say(SFailed);
end;

procedure TQ3GammaControl.Restore;
begin
  if not FApplied then
    Exit;
  FApplied := False;
  if not FHardware.SetRamp(FOld) then
    Say(SFailed);
end;

end.
