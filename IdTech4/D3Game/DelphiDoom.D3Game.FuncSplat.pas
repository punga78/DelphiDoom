{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idFuncSplat (func_splat)                  }
{                                                                              }
{  Port of Doom 3 (id Software): game\Misc.h, Misc.cpp (idFuncSplat: Spawn,    }
{  Event_Activate, Event_Splat). The decal goes to idGameLocal::ProjectDecal   }
{  (the render world of the game, when there is one).                          }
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
unit DelphiDoom.D3Game.FuncSplat;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.DoomScript.EventDef, DelphiDoom.DoomScript.EventRegistry, DelphiDoom.D3Game.ClassBase,
  DelphiDoom.D3Game.ClassSystem, DelphiDoom.D3Game.EntityEvents, DelphiDoom.D3Game.Local,
  DelphiDoom.D3Game.FuncEmitter;

type
  /// <summary>
  ///   idFuncSplat: an emitter that, a moment after every <c>activate</c> (<c>splatDelay</c>), projects
  ///   <c>splatCount</c> decals, each with a material chosen among the <c>mtr_splat*</c> keys, along the third axis
  ///   of its physics (<c>splatDistance</c>, <c>splatSize</c>, <c>splatAngle</c>).
  /// </summary>
  TD3FuncSplat = class(TD3FuncEmitter)
  strict private
    FSplatEvent: TDoomScriptEventDef;
    FSplatCount: Integer;
    procedure EventSplat;
  protected
    /// <summary>idFuncSplat::Event_Activate: the emitter, then the splat after a delay, then <c>snd_spurt</c></summary>
    procedure ActivateEmitter; override;
  public
    /// <summary>idFuncSplat::Spawn, which does nothing</summary>
    class procedure SpawnClass(const AInstance: TD3Class); static;
    /// <summary>The <c>EVENT</c> lines: <c>&lt;Splat&gt;</c> (<c>activate</c> is the virtual of the emitter)</summary>
    class procedure DeclareEvents(const AType: TD3TypeInfo; const ASplat: TDoomScriptEventDef); static;
    /// <summary>
    ///   Declares <c>idFuncSplat</c> (superclass <c>idFuncEmitter</c>, which must be declared too); call it before
    ///   <c>TD3ClassSystem.Init</c>.
    /// </summary>
    class procedure Declare(const AClasses: TD3ClassSystem; const ARegistry: TDoomScriptEventRegistry;
      const AGame: TD3GameLocal); static;
    /// <summary>The decals projected since the spawn (idGameLocal::ProjectDecal calls)</summary>
    property SplatCount: Integer read FSplatCount;
  end;

implementation

uses
  DelphiDoom.DoomScript.Types, DelphiDoom.MathCore.Float.Mat3, DelphiDoom.D3Game.Types;

const
  SSplatClass = 'idFuncSplat';
  SEmitterClass = 'idFuncEmitter';
  SSplatEvent = '<Splat>';

class procedure TD3FuncSplat.Declare(const AClasses: TD3ClassSystem; const ARegistry: TDoomScriptEventRegistry;
  const AGame: TD3GameLocal);
var
  LGame: TD3GameLocal;
  LSplat: TDoomScriptEventDef;
begin
  LGame := AGame;
  LSplat := ARegistry.Define(SSplatEvent);
  DeclareEvents(AClasses.Declare(SSplatClass, SEmitterClass,
    function: TD3Class
    var
      LSelf: TD3FuncSplat;
    begin
      LSelf := TD3FuncSplat.Create(LGame, LGame);
      LSelf.FSplatEvent := LSplat;
      Result := LSelf;
    end, TD3FuncSplat.SpawnClass), LSplat);
end;

class procedure TD3FuncSplat.DeclareEvents(const AType: TD3TypeInfo; const ASplat: TDoomScriptEventDef);
begin
  AType.AddEvent(ASplat,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3FuncSplat(ATarget).EventSplat;
    end);
end;

class procedure TD3FuncSplat.SpawnClass(const AInstance: TD3Class);
begin
end;

procedure TD3FuncSplat.ActivateEmitter;
var
  LLength: Integer;
begin
  inherited ActivateEmitter;
  PostEventSec(FSplatEvent, SpawnArgs.GetFloat('splatDelay', '0.25'));
  StartSound('snd_spurt', D3_SND_CHANNEL_ANY, 0, LLength);
end;

procedure TD3FuncSplat.EventSplat;
var
  LCount, LIndex, LLength: Integer;
  LSplat: AnsiString;
  LAxis: TIdMat3;
begin
  LCount := SpawnArgs.GetInt('splatCount', '1');
  for LIndex := 0 to LCount - 1 do
  begin
    if not Assigned(Game) then
      Continue;
    LSplat := Game.RandomPrefix(SpawnArgs, 'mtr_splat');
    if Length(LSplat) = 0 then
      Continue;
    Inc(FSplatCount);
    LAxis := GetPhysics.GetAxis;
    Game.ProjectDecal(GetPhysics.GetOrigin, LAxis.Rows[2], SpawnArgs.GetFloat('splatDistance', '128'), True,
      SpawnArgs.GetFloat('splatSize', '128'), LSplat, SpawnArgs.GetFloat('splatAngle', '0'));
  end;
  StartSound('snd_splat', D3_SND_CHANNEL_ANY, 0, LLength);
end;

end.
