{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idTarget_LightFadeOut                     }
{                                                                              }
{  Port of Doom 3 (id Software): game\Target.h, Target.cpp                     }
{  (idTarget_LightFadeOut).                                                    }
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
unit DelphiDoom.D3Game.Target.LightFadeOut;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.EntityEvents, DelphiDoom.D3Game.Target;

type
  /// <summary>
  ///   idTarget_LightFadeOut: <c>activate</c> fades the targets that are lights to black, in the seconds of
  ///   <c>fadetime</c>
  /// </summary>
  TD3TargetLightFadeOut = class(TD3Target)
  strict private
    procedure EventActivate;
  public
    /// <summary>The <c>EVENT</c> lines: <c>activate</c></summary>
    class procedure DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents); static;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.DoomScript.Types, DelphiDoom.DoomScript.EventDef, DelphiDoom.Scanner.IdDict,
  DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Light;

const
  SNotALight = '''%s'' targets non-light ''%s''';

class procedure TD3TargetLightFadeOut.DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents);
begin
  AType.AddEvent(AEvents.Activate,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3TargetLightFadeOut(ATarget).EventActivate;
    end);
end;

procedure TD3TargetLightFadeOut.EventActivate;
var
  LIndex: Integer;
  LEntity: TD3Entity;
  LSeconds: Single;
begin
  LSeconds := SpawnArgs.GetFloat('fadetime');
  for LIndex := 0 to NumTargets - 1 do
  begin
    LEntity := GetTarget(LIndex);
    if not Assigned(LEntity) then
      Continue;
    if LEntity is TD3Light then
      TD3Light(LEntity).FadeOut(LSeconds)
    else
      Game.Printf(AnsiString(Format(SNotALight, [string(GetName), string(LEntity.GetName)])));
  end;
end;

end.
