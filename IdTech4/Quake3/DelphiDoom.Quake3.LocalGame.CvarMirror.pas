{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - the variables of the server the menus read  }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): sv_running of   }
{  SV_SpawnServer and SV_Shutdown (sv_init.c), InGame_MenuInit (ui_ingame.c).  }
{  Copyright (C) 1999-2005 Id Software, Inc. This unit is derived from the     }
{  Quake III Arena source code and is therefore available under the GNU        }
{  General Public License, version 2 or (at your option) any later version.    }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.LocalGame.CvarMirror;
{$I DelphiDoom.Quake3.inc}

interface

uses
  System.SysUtils, DelphiDoom.Console.Q3.Intf, DelphiDoom.Quake3.LocalGame.Intf;

type
  /// <summary>
  ///   The C has one console, so the menus read the variables of the server; here they are copied into the console of
  ///   the client: "sv_running" always, "bot_enable" and "g_gametype" while a server runs. A value is copied when the
  ///   one of the server changes, so that what was typed or chosen on the client is not overwritten at every frame
  /// </summary>
  TQ3ServerCvarMirror = class(TInterfacedObject, IQ3ServerCvarMirror)
  strict private
    const
      MIRRORED: array[0..1] of AnsiString = ('bot_enable', 'g_gametype');
    var
      FClientCVars: IQ3CVarSystem;
      FServerCVars: IQ3CVarSystem;
      FServerRunning: TFunc<Boolean>;
      FWasRunning: Boolean;
      FLastValues: array[0..1] of AnsiString;
    procedure ServerChanged(ARunning: Boolean);
  public
    /// <summary>Creates "sv_running" (0) on the client; EArgumentNilException if one of the three is nil</summary>
    constructor Create(const AClientCVars, AServerCVars: IQ3CVarSystem; const AServerRunning: TFunc<Boolean>);
    /// <inheritdoc/>
    procedure Update;
  end;

implementation

uses
  DelphiDoom.Console.Q3.Types;

const
  SServerRunning: AnsiString = 'sv_running';

{ TQ3ServerCvarMirror }

constructor TQ3ServerCvarMirror.Create(const AClientCVars, AServerCVars: IQ3CVarSystem;
  const AServerRunning: TFunc<Boolean>);
begin
  inherited Create;
  if not Assigned(AClientCVars) then
    raise EArgumentNilException.Create('AClientCVars');
  if not Assigned(AServerCVars) then
    raise EArgumentNilException.Create('AServerCVars');
  if not Assigned(AServerRunning) then
    raise EArgumentNilException.Create('AServerRunning');
  FClientCVars := AClientCVars;
  FServerCVars := AServerCVars;
  FServerRunning := AServerRunning;
  FClientCVars.Get(SServerRunning, '0', Q3_CVAR_ROM);
end;

// SV_SpawnServer and SV_Shutdown write sv_running; a new server says its variables again
procedure TQ3ServerCvarMirror.ServerChanged(ARunning: Boolean);
var
  LIndex: Integer;
begin
  FWasRunning := ARunning;
  if ARunning then
    FClientCVars.SetValueText(SServerRunning, '1')
  else
    FClientCVars.SetValueText(SServerRunning, '0');
  for LIndex := Low(FLastValues) to High(FLastValues) do
    FLastValues[LIndex] := '';
end;

procedure TQ3ServerCvarMirror.Update;
var
  LRunning: Boolean;
  LIndex: Integer;
  LValue: AnsiString;
begin
  LRunning := FServerRunning();
  if LRunning <> FWasRunning then
    ServerChanged(LRunning);
  if not LRunning then
    Exit;
  for LIndex := Low(MIRRORED) to High(MIRRORED) do
  begin
    LValue := FServerCVars.VariableString(MIRRORED[LIndex]);
    if LValue = FLastValues[LIndex] then
      Continue;
    FLastValues[LIndex] := LValue;
    FClientCVars.SetValueText(MIRRORED[LIndex], LValue);
  end;
end;

end.
