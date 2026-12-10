{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the script machine at the start and at    }
{  the end of a map                                                            }
{                                                                              }
{  Port of Doom 3 (id Software): game\Game_local.cpp (InitScriptForMap) and    }
{  the call to idProgram::Restart of MapShutdown.                              }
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
unit DelphiDoom.D3Game.MapScript;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.DoomScript.Machine, DelphiDoom.D3Game.MapScript.Intf;

type
  /// <summary>
  ///   <c>ID3MapScript</c> over a script machine (not owned). The program of the machine must have been started
  ///   (<c>ScriptProgram.Startup</c>): <c>Restart</c> goes back to what it had then.
  /// </summary>
  TD3MapScript = class(TInterfacedObject, ID3MapScript)
  strict private
    FMachine: TDoomScriptMachine;
  public
    /// <summary>Over the machine of the game</summary>
    constructor Create(const AMachine: TDoomScriptMachine);
    /// <summary>idGameLocal::InitScriptForMap</summary>
    procedure InitForMap;
    /// <summary>idProgram::Restart</summary>
    procedure Restart;
  end;

implementation

uses
  DelphiDoom.DoomScript.Defs, DelphiDoom.DoomScript.Thread;

const
  SFrameCommandsThread = 'frameCommands';
  // SCRIPT_DEFAULTFUNC of Game.h
  SDefaultFunction = 'doom_main';

constructor TD3MapScript.Create(const AMachine: TDoomScriptMachine);
begin
  inherited Create;
  FMachine := AMachine;
end;

procedure TD3MapScript.InitForMap;
var
  LFrameCommands: TDoomScriptThread;
  LFunction: TDoomScriptFunction;
  LThread: TDoomScriptThread;
begin
  // the thread of the frame commands of the animations: nothing runs them here, but it takes a thread number as in
  // the original; Restart frees it
  LFrameCommands := FMachine.CreateThread;
  LFrameCommands.ManualDelete;
  LFrameCommands.SetThreadName(SFrameCommandsThread);

  // the main game script function (not the level specific main)
  LFunction := FMachine.ScriptProgram.FindFunction(SDefaultFunction);
  if Assigned(LFunction) then
  begin
    LThread := FMachine.CreateThread(LFunction);
    // thread has finished executing, so delete it
    if LThread.Start then
      LThread.Free;
  end;
end;

procedure TD3MapScript.Restart;
begin
  FMachine.ScriptProgram.Restart;
end;

end.
