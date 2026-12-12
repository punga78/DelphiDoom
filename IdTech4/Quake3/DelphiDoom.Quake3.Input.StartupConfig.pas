{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - the configuration files of the start        }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): the "exec"      }
{  lines of Com_Init (common.c).                                               }
{  Copyright (C) 1999-2005 Id Software, Inc. This unit is derived from the     }
{  Quake III Arena source code and is therefore available under the GNU        }
{  General Public License, version 2 or (at your option) any later version.    }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.Input.StartupConfig;
{$I DelphiDoom.Quake3.inc}

interface

uses
  DelphiDoom.Console.Q3.Intf;

type
  /// <summary>
  ///   What the console of the window runs when it opens: default.cfg of the game, then the bindings of the program
  ///   (the keys that answered before there were bindings: a default.cfg that says otherwise or nothing does not
  ///   change them), then autoexec.cfg of the player, which has the last word. q3config.cfg is not run (the
  ///   program never writes it); a file that is not there is not an error
  /// </summary>
  TQ3StartupConfig = class sealed
  public
    /// <summary>The lines in the order they run</summary>
    class function Lines: TArray<AnsiString>; static;
    /// <summary>Cbuf_AddText of the lines and Cbuf_Execute. EArgumentNilException if ABuffer is nil</summary>
    class procedure Run(const ABuffer: IQ3CommandBuffer); static;
  end;

implementation

uses
  System.SysUtils;

{ TQ3StartupConfig }

class function TQ3StartupConfig.Lines: TArray<AnsiString>;
begin
  Result := TArray<AnsiString>.Create(
    'exec default.cfg',
    'bind w +forward', 'bind s +back', 'bind a +moveleft', 'bind d +moveright',
    'bind UPARROW +forward', 'bind DOWNARROW +back', 'bind LEFTARROW +left', 'bind RIGHTARROW +right',
    'bind PGUP +lookup', 'bind PGDN +lookdown',
    'bind SPACE +moveup', 'bind c +movedown', 'bind SHIFT +speed', 'bind ALT +strafe',
    'bind CTRL +attack', 'bind MOUSE1 +attack', 'bind ENTER +button2',
    'bind 1 "weapon 1"', 'bind 2 "weapon 2"', 'bind 3 "weapon 3"', 'bind 4 "weapon 4"', 'bind 5 "weapon 5"',
    'bind 6 "weapon 6"', 'bind 7 "weapon 7"', 'bind 8 "weapon 8"', 'bind 9 "weapon 9"', 'bind 0 "weapon 10"',
    'bind MWHEELUP weapprev', 'bind MWHEELDOWN weapnext',
    'exec autoexec.cfg');
end;

class procedure TQ3StartupConfig.Run(const ABuffer: IQ3CommandBuffer);
var
  LLine: AnsiString;
begin
  if not Assigned(ABuffer) then
    raise EArgumentNilException.Create('ABuffer');
  // "exec" puts the text of its file before the lines that wait, so the order stays
  for LLine in Lines do
    ABuffer.AddText(LLine + #10);
  ABuffer.Execute;
end;

end.
