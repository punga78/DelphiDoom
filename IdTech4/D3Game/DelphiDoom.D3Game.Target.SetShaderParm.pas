{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idTarget_SetShaderParm                    }
{                                                                              }
{  Port of Doom 3 (id Software): game\Target.h, Target.cpp (idTarget_SetShaderParm).  }
{  Based on the Doom 3 GPL Source Code (id Software).                          }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.           }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.Target.SetShaderParm;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.EntityEvents, DelphiDoom.D3Game.Target;

type
  /// <summary>
  ///   idTarget_SetShaderParm: <c>activate</c> gives the targets the colour of the <c>_color</c> key (if it is
  ///   there) and the <c>shaderParm0</c>..<c>shaderParm11</c> keys that it has. With <c>toggle</c> a value of 0 or 1
  ///   is flipped in its own keys for the next time.
  /// </summary>
  TD3TargetSetShaderParm = class(TD3Target)
  strict private
    procedure ColorTargets;
    procedure SetTargetsShaderParm(const AIndex: Integer; const AValue: Single);
    procedure EventActivate;
  public
    /// <summary>The <c>EVENT</c> lines: <c>activate</c></summary>
    class procedure DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents); static;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Scanner.IdDict, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.DoomScript.Types,
  DelphiDoom.DoomScript.EventDef, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.Entity;

class procedure TD3TargetSetShaderParm.DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents);
begin
  AType.AddEvent(AEvents.Activate,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3TargetSetShaderParm(ATarget).EventActivate;
    end);
end;

procedure TD3TargetSetShaderParm.ColorTargets;
var
  LColor: TIdVec3;
  LIndex: Integer;
  LEntity: TD3Entity;
begin
  if not SpawnArgs.GetVector('_color', '1 1 1', LColor) then
    Exit;
  for LIndex := 0 to NumTargets - 1 do
  begin
    LEntity := GetTarget(LIndex);
    if Assigned(LEntity) then
      LEntity.SetColor(LColor.X, LColor.Y, LColor.Z);
  end;
end;

procedure TD3TargetSetShaderParm.SetTargetsShaderParm(const AIndex: Integer; const AValue: Single);
var
  LIndex: Integer;
  LEntity: TD3Entity;
begin
  for LIndex := 0 to NumTargets - 1 do
  begin
    LEntity := GetTarget(LIndex);
    if Assigned(LEntity) then
      LEntity.SetShaderParm(AIndex, AValue);
  end;
end;

procedure TD3TargetSetShaderParm.EventActivate;
var
  LParm: Integer;
  LValue: Single;
  LKey: AnsiString;
begin
  // set the color on the targets
  ColorTargets;

  // set any shader parms on the targets
  for LParm := 0 to D3_MAX_SHADER_PARMS - 1 do
  begin
    LKey := AnsiString('shaderParm' + IntToStr(LParm));
    if SpawnArgs.GetFloat(LKey, '0', LValue) then
    begin
      SetTargetsShaderParm(LParm, LValue);
      if SpawnArgs.GetBool('toggle') and ((LValue = 0) or (LValue = 1)) then
        SpawnArgs.SetFloat(LKey, Trunc(LValue) xor 1);
    end;
  end;
end;

end.
