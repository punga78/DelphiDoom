//------------------------------------------------------------------------------
//
//  DelphiHexen is a source port of the game Hexen and it is
//  based on original Linux Doom as published by "id Software", on
//  Hexen source as published by "Raven" software and DelphiDoom
//  as published by Jim Valavanis.
//  Copyright (C) 2004-2022 by Jim Valavanis
//
//  This program is free software; you can redistribute it and/or
//  modify it under the terms of the GNU General Public License
//  as published by the Free Software Foundation; either version 2
//  of the License, or (at your option) any later version.
//
//  This program is distributed in the hope that it will be useful,
//  but WITHOUT ANY WARRANTY; without even the implied warranty of
//  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
//  GNU General Public License for more details.
//
//  You should have received a copy of the GNU General Public License
//  along with this program; if not, write to the Free Software
//  Foundation, Inc., 59 Temple Place - Suite 330, Boston, MA
//  02111-1307, USA.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit g_demo;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Engine.Platform.Intf,
  d_ticcmd;

//==============================================================================
//
// G_FinishedDemoPlayback
//
//==============================================================================
procedure G_FinishedDemoPlayback;

//==============================================================================
//
// G_DoPlayDemo
//
//==============================================================================
procedure G_DoPlayDemo;

//==============================================================================
//
// G_ReadDemoTiccmd
//
//==============================================================================
procedure G_ReadDemoTiccmd(ACommand: Pticcmd_t);

//==============================================================================
//
// G_WriteDemoTiccmd
//
//==============================================================================
procedure G_WriteDemoTiccmd(ACommand: Pticcmd_t);

//==============================================================================
//
// G_DeferedPlayDemo
//
//==============================================================================
function G_DeferedPlayDemo(const AName: string): boolean;

//==============================================================================
//
// G_CmdPlayDemo
//
//==============================================================================
procedure G_CmdPlayDemo(const AName: string);

{ Only called by startup code. }

//==============================================================================
//
// G_RecordDemo
//
//==============================================================================
procedure G_RecordDemo(const AName: string);

//==============================================================================
//
// G_BeginRecording
//
//==============================================================================
procedure G_BeginRecording;

//==============================================================================
//
// G_TimeDemo
//
//==============================================================================
procedure G_TimeDemo(const AName: string);

//==============================================================================
//
// G_CheckDemoStatus
//
//==============================================================================
function G_CheckDemoStatus: boolean;

//==============================================================================
//
// G_ConfigureFiles
// The files, given by the composition root
//
//==============================================================================
procedure G_ConfigureFiles(const AFiles: IEngineFiles);

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #266):
  ///   same unit, no virtual call and no interface. The old names stay in the interface as one line delegates
  /// </summary>
  TGameDemoRoutines = class sealed
  public
    class var
      demoversion: byte;
  strict private
    /// <summary>The files given by the composition root; I_Error when they are missing</summary>
    class function G_Files: IEngineFiles; static;
    /// <summary>Enlarges the buffer of the demo being recorded</summary>
    class procedure G_IncreaseDemoBuffer; static;
    /// <summary>Loads the demo from a file, false when there is no such file</summary>
    class function G_DoPlayExternalDemo(const AName: string): boolean; static;
  public
    /// <summary>Ends the playback of a demo and restores the compatibility mode</summary>
    class procedure G_FinishedDemoPlayback; static;
    /// <summary>Starts the playback of the demo requested for the next tic</summary>
    class procedure G_DoPlayDemo; static;
    /// <summary>Reads the next command of the demo being played</summary>
    class procedure G_ReadDemoTiccmd(ACommand: Pticcmd_t); static;
    /// <summary>Appends a command to the demo being recorded</summary>
    class procedure G_WriteDemoTiccmd(ACommand: Pticcmd_t); static;
    /// <summary>Requests the playback of a demo, false when it is not found</summary>
    class function G_DeferedPlayDemo(const AName: string): boolean; static;
    /// <summary>Console command that plays a demo</summary>
    class procedure G_CmdPlayDemo(const AName: string); static;
    /// <summary>Prepares the recording of a demo</summary>
    class procedure G_RecordDemo(const AName: string); static;
    /// <summary>Writes the header of the demo and starts the recording</summary>
    class procedure G_BeginRecording; static;
    /// <summary>Plays a demo as fast as possible to time it</summary>
    class procedure G_TimeDemo(const AName: string); static;
    /// <summary>Closes a demo after a death or a level end; true when the demo loop goes on</summary>
    class function G_CheckDemoStatus: boolean; static;
    /// <summary>Gives the files (composition root)</summary>
    class procedure G_ConfigureFiles(const AFiles: IEngineFiles); static;
  end;

implementation

uses
  DelphiDoom.Demo.Types,
  DelphiDoom.Demo.Profiles,
  DelphiDoom.Demo.HeaderCodec,
  DelphiDoom.Demo.CommandCodec,
  d_delphi,
  c_cmds,
  d_main,
  d_event,
  g_game,
  i_system,
  info,
  m_rnd,
  m_argv,
  p_mobj_h,
  doomdef,
  w_wad,
  z_zone;

var
  // given by the composition root
  g_files_ref: IEngineFiles = nil;

procedure G_FinishedDemoPlayback;
begin
  TGameDemoRoutines.G_FinishedDemoPlayback;
end;

procedure G_DoPlayDemo;
begin
  TGameDemoRoutines.G_DoPlayDemo;
end;

procedure G_ReadDemoTiccmd(ACommand: Pticcmd_t);
begin
  TGameDemoRoutines.G_ReadDemoTiccmd(ACommand);
end;

procedure G_WriteDemoTiccmd(ACommand: Pticcmd_t);
begin
  TGameDemoRoutines.G_WriteDemoTiccmd(ACommand);
end;

function G_DeferedPlayDemo(const AName: string): boolean;
begin
  Result := TGameDemoRoutines.G_DeferedPlayDemo(AName);
end;

procedure G_CmdPlayDemo(const AName: string);
begin
  TGameDemoRoutines.G_CmdPlayDemo(AName);
end;

procedure G_RecordDemo(const AName: string);
begin
  TGameDemoRoutines.G_RecordDemo(AName);
end;

procedure G_BeginRecording;
begin
  TGameDemoRoutines.G_BeginRecording;
end;

procedure G_TimeDemo(const AName: string);
begin
  TGameDemoRoutines.G_TimeDemo(AName);
end;

function G_CheckDemoStatus: boolean;
begin
  Result := TGameDemoRoutines.G_CheckDemoStatus;
end;

procedure G_ConfigureFiles(const AFiles: IEngineFiles);
begin
  TGameDemoRoutines.G_ConfigureFiles(AFiles);
end;

//==============================================================================
//
// G_ConfigureFiles
//
//==============================================================================
class procedure TGameDemoRoutines.G_ConfigureFiles(const AFiles: IEngineFiles);
begin
  g_files_ref := AFiles;
end;

//==============================================================================
//
// G_Files
//
//==============================================================================
class function TGameDemoRoutines.G_Files: IEngineFiles;
begin
  if not Assigned(g_files_ref) then
    I_Error('G_ConfigureFiles() was not called: the files are missing');
  result := g_files_ref;
end;

//
// DEMO PLAYBACK
//
type
  /// <summary>Global state of the unit (issue #266, wave 9)</summary>
  TGameDemoData = class sealed
  public
    class var
      compatibility_done: boolean;
      demobuffer: PByteArray;
      demo_p: PByteArray;
      demoend: PByte;
      externaldemo: boolean;
  end;

var
  demoname: string;

const
  DEMOMARKER = $80;

//==============================================================================
//
// G_FinishedDemoPlayback
//
//==============================================================================
class procedure TGameDemoRoutines.G_FinishedDemoPlayback;
begin
  TGameSession.DemoPlayback := false;
  // Restore old compatibility mode
  TGameSession.CompatibilityMode := TGameSession.OldCompatibilityMode;
end;

(*
===================
=
= G_CheckDemoStatus
=
= Called after a death or level completion to allow demos to be cleaned up
= Returns true if a new demo loop action will take place
===================
*)

//==============================================================================
//
// G_CheckDemoStatus
//
//==============================================================================
class function TGameDemoRoutines.G_CheckDemoStatus: boolean;
var
  LEndtime: integer;
begin
  if TGameSession.TimingDemo then
  begin
    LEndtime := I_GetTime;
    // The result goes to the log and the program ends like after a single demo: with I_Error it was a
    // message box that waited for a click while the worker threads kept running (#147)
    printf('G_CheckDemoStatus(): timed %d gametics in %d realtics'#13#10, [TGameSession.GameTic, LEndtime - TGameSession.starttime]);
    TGameSession.TimingDemo := false;
    TGameSession.SingleDemo := true;
  end;

  if TGameSession.DemoPlayback then
  begin
    if TGameSession.SingleDemo then
      I_Quit;

    Z_Free(TGameDemoData.demoBuffer);
    G_FinishedDemoPlayback;
    TGameSession.ResetForNewGame;
    TMainRoutines.D_AdvanceDemo;
    result := true;
    exit;
  end;

  if TGameSession.DemoRecording then
  begin
    TGameDemoData.demo_p[0] := DEMOMARKER;
    TGameDemoData.demo_p := @TGameDemoData.demo_p[1];

    TGameDemoRoutines.G_Files.WriteFile(demoname, TGameDemoData.demobuffer, TDelphiRoutines.pDiff(TGameDemoData.demo_p, TGameDemoData.demobuffer, SizeOf(byte)));
    Z_Free(TGameDemoData.demobuffer);
    TGameSession.DemoRecording := false;
    I_Error('G_CheckDemoStatus(): Demo %s recorded', [demoname]);
  end;

  result := false;
end;

//==============================================================================
//
// G_ReadDemoTiccmd
//
//==============================================================================
class procedure TGameDemoRoutines.G_ReadDemoTiccmd(ACommand: Pticcmd_t);
var
  LPosition: System.PByte;
  LCommand: TDemoCommand;
begin
  if TGameDemoData.demo_p[0] = DEMOMARKER then
  begin
    // end of demo data stream
    G_CheckDemoStatus;
    exit;
  end;

  LPosition := System.PByte(TGameDemoData.demo_p);
  TDemoCommandCodec.Read(LPosition, dlHeretic, demoversion, false, LCommand);
  TGameDemoData.demo_p := PByteArray(LPosition);

  ACommand.forwardmove := LCommand.ForwardMove;
  ACommand.sidemove := LCommand.SideMove;
  ACommand.angleturn := LCommand.AngleTurn;
  ACommand.buttons := LCommand.Buttons;
  ACommand.lookfly := LCommand.LookFly;
  ACommand.arti := LCommand.Arti;
  ACommand.lookleftright := LCommand.LookLeftRight;
  ACommand.jump_crouch := LCommand.JumpCrouch;
  ACommand.lookupdown16 := LCommand.LookUpDown16; // JVAL Smooth Look Up/Down
  ACommand.lookupdown := LCommand.LookUpDown; // JVAL unused :)
end;

//==============================================================================
// G_IncreaseDemoBuffer
//
// DEMO RECORDING
//
// Increase the size of the demo buffer to allow unlimited demos
//
//==============================================================================
class procedure TGameDemoRoutines.G_IncreaseDemoBuffer;
var
  LCurrent_length: integer;
  LNew_demobuffer: PByteArray;
  LNew_demop: PByteArray;
  LNew_length: integer;
begin
  // Find the current size

  LCurrent_length := NativeInt(TGameDemoData.demoend) - NativeInt(TGameDemoData.demobuffer);

  // Generate a new buffer twice the size
  LNew_length := LCurrent_length + $80000;

  LNew_demobuffer := TZoneRoutines.Z_Malloc2(LNew_length, PU_STATIC, nil);
  if not Assigned(LNew_demobuffer) then
    TGameDemoRoutines.G_CheckDemoStatus;

  LNew_demop := @LNew_demobuffer[NativeInt(TGameDemoData.demo_p) - NativeInt(TGameDemoData.demobuffer)];

  // Copy over the old data

  TDelphiRoutines.memcpy(LNew_demobuffer, TGameDemoData.demobuffer, LCurrent_length);

  // Free the old buffer and point the demo pointers at the new buffer.

  Z_Free(TGameDemoData.demobuffer);

  TGameDemoData.demobuffer := LNew_demobuffer;
  TGameDemoData.demo_p := LNew_demop;
  TGameDemoData.demoend := @TGameDemoData.demobuffer[LNew_length];
end;

//==============================================================================
//
// G_WriteDemoTiccmd
//
//==============================================================================
class procedure TGameDemoRoutines.G_WriteDemoTiccmd(ACommand: Pticcmd_t);
var
  LCommand: TDemoCommand;
begin
  if TGameSession.gamekeydown[Ord('q')] then // press q to end demo recording
    G_CheckDemoStatus;

  LCommand := Default(TDemoCommand);
  LCommand.ForwardMove := ACommand.forwardmove;
  LCommand.SideMove := ACommand.sidemove;
  LCommand.AngleTurn := ACommand.angleturn;
  LCommand.Buttons := ACommand.buttons;
  LCommand.LookFly := ACommand.lookfly;
  LCommand.Arti := ACommand.arti;
  LCommand.LookLeftRight := ACommand.lookleftright;
  LCommand.JumpCrouch := ACommand.jump_crouch;
  LCommand.LookUpDown16 := ACommand.lookupdown16; // JVAL Smooth Look Up/Down
  TDemoCommandCodec.Write(System.PByte(TGameDemoData.demo_p), dlHeretic, LCommand);

  if NativeInt(TGameDemoData.demo_p) >= NativeInt(TGameDemoData.demoend) - 2 * SizeOf(ticcmd_t) then
    TGameDemoRoutines.G_IncreaseDemoBuffer;

  G_ReadDemoTiccmd(ACommand);  // make SURE it is exactly the same
end;

//==============================================================================
//
// G_RecordDemo
//
//==============================================================================
class procedure TGameDemoRoutines.G_RecordDemo(const AName: string);
var
  LIndex: integer;
  LMaxsize: integer;
begin
  TGameSession.UserGame := false;
  demoname := AName;
  if CharPos('.', demoname) = 0 then
    demoname := demoname + '.lmp';

  LIndex := M_CheckParm ('-maxdemo');
  if (LIndex <> 0) and (LIndex < TArgvRoutines.myargc - 1) then
    LMaxsize := atoi(myargv[LIndex + 1]) * 1024
  else
    LMaxsize := SAVEGAMESIZE;

  repeat
    TGameDemoData.demobuffer := TZoneRoutines.Z_Malloc2(LMaxsize, PU_STATIC, nil);
    if not Assigned(TGameDemoData.demobuffer) then
      LMaxsize := LMaxsize * 3 div 4;
  until Assigned(TGameDemoData.demobuffer);

  TGameDemoData.demoend := @TGameDemoData.demobuffer[LMaxsize];

  TGameSession.DemoRecording := true;
  TInfoRoutines.Info_Init(true); // JVAL: Start thinkers

end;

//==============================================================================
//
// G_BeginRecording
//
//==============================================================================
class procedure TGameDemoRoutines.G_BeginRecording;
var
  LIndex: integer;
  LPosition: System.PByte;
  LHeader: TDemoHeader;
begin
  TGameDemoData.demo_p := TGameDemoData.demobuffer;
  demoversion := VERSION;

  LHeader := Default(TDemoHeader);
  LHeader.Version := VERSION;
  LHeader.Skill := Ord(TGameSession.GameSkill);
  LHeader.Episode := TGameSession.GameEpisode;
  LHeader.Map := TGameSession.GameMap;
  LHeader.Deathmatch := TGameSession.DeathMatch;
  LHeader.Respawn := TGameSession.RespawnParm;
  LHeader.Fast := TGameSession.FastParm;
  LHeader.NoMonsters := TGameSession.NoMonsters;
  LHeader.Compatibility := TGameSession.CompatibilityMode;
  LHeader.SpawnRandomMonsters := spawnrandommonsters;
  LHeader.Seed := TEngineRandomRoutines.M_GetSystemRandomSeed;
  LHeader.ConsolePlayer := TGameSession.ConsolePlayer;
  for LIndex := 0 to MAXPLAYERS - 1 do
    LHeader.PlayersInGame[LIndex] := TGameSession.PlayerInGame[LIndex];

  LPosition := System.PByte(TGameDemoData.demo_p);
  TDemoHeaderCodec.Write(LPosition, TDemoProfiles.Hexen(MAXPLAYERS), LHeader);
  TGameDemoData.demo_p := PByteArray(LPosition);
end;

//
// G_PlayDemo
//
var
  defdemoname: string;

//==============================================================================
//
// G_DoPlayExternalDemo
//
//==============================================================================
class function TGameDemoRoutines.G_DoPlayExternalDemo(const AName: string): boolean;
var
  LDmname: string;
begin
  LDmname := AName;
  if not fexists(LDmname) then
    if M_CheckParmCDROM then
      LDmname := CD_WORKDIR + LDmname;
  if fexists(LDmname) then
  begin
    TGameDemoData.externaldemo := true;
    defdemoname := LDmname;
    TGameSession.GameAction := ga_playdemo;
    printf('Playing demo %s'#13#10, [defdemoname]);
    result := true;
    exit;
  end;
  result := false;
end;

//==============================================================================
//
// G_DeferedPlayDemo
//
//==============================================================================
class function TGameDemoRoutines.G_DeferedPlayDemo(const AName: string): boolean;
var
  LDmname: string;
  LDmname2: string;
  LDefdemoname8: char8_t;
  LIndex: integer;
  LPdot: integer;
begin
  LDmname := AName;
  for LIndex := 0 to 9 do
    if itoa(LIndex) = AName then
    begin
      sprintf(LDmname, 'demo%d', [LIndex]);
      break;
    end;

  LPdot := CharPos('.', LDmname);
  if ((Length(LDmname) <= 8) and (LPdot = 0)) or ((LPdot < 9) and (LPdot <> 0)) then
  begin
    TWadRoutines.ExtractFileBase8(LDmname, LDefdemoname8);
    defdemoname := TWadRoutines.char8tostring(LDefdemoname8);
    if TWadRoutines.W_CheckNumForName(defdemoname) >= 0 then
    begin
      TGameDemoData.externaldemo := false;
      TGameSession.GameAction := ga_playdemo;
      printf('Playing demo %s'#13#10, [defdemoname]);
      result := true;
      exit;
    end;
  end;

  // JVAL
  // Playdemo command also looks for a filename in current or CD_WORK directory
  LDmname2 := LDmname;
  if LPdot = 0 then
    LDmname := LDmname + '.lmp';
  if TGameDemoRoutines.G_DoPlayExternalDemo(LDmname) then
  begin
    result := true;
    exit;
  end;

  if LPdot = 0 then
  begin
    LDmname := LDmname2 + '.dem';
    if TGameDemoRoutines.G_DoPlayExternalDemo(LDmname) then
    begin
      result := true;
      exit;
    end;
  end;

  I_Warning('G_DeferedPlayDemo(): Can not find demo %s.'#13#10, [defdemoname]);
  result := false;
end;

//==============================================================================
//
// G_CmdPlayDemo
//
//==============================================================================
class procedure TGameDemoRoutines.G_CmdPlayDemo(const AName: string);
begin
  if G_DeferedPlayDemo(AName) then
    C_ExecuteCmd('closeconsole', '1');
end;

//==============================================================================
//
// G_DoPlayDemo
//
//==============================================================================
class procedure TGameDemoRoutines.G_DoPlayDemo;
var
  LSkill: skill_t;
  LIndex, LEpisode, LMap: integer;
  LLump: integer;
  LLen: integer;
  LOldspawnrandommonsters: boolean;
  LProfile: TDemoHeaderProfile;
  LPosition: System.PByte;
  LHeader: TDemoHeader;
begin
  TGameSession.GameAction := ga_nothing;
  if TGameDemoData.externaldemo then
    LLen := TGameDemoRoutines.G_Files.ReadFile(defdemoname, pointer(TGameDemoData.demobuffer))
  else
  begin
    LLump := TWadRoutines.W_GetNumForName(defdemoname);
    TGameDemoData.demobuffer := TWadRoutines.W_CacheLumpNum(LLump, PU_STATIC);
    LLen := TWadRoutines.W_LumpLength(LLump);
  end;

  TGameDemoData.demo_p := TGameDemoData.demobuffer;
  TGameDemoData.demoend := @TGameDemoData.demo_p[LLen];

  LProfile := TDemoProfiles.Hexen(MAXPLAYERS);
  LPosition := System.PByte(TGameDemoData.demo_p);
  TDemoHeaderCodec.ReadVersion(LPosition, LProfile.Magic, demoversion);
  TGameDemoData.demo_p := PByteArray(LPosition);

  if demoversion < VERSION142 then
  begin
    I_Warning('G_DoPlayDemo(): Demo is from an unsupported game version = %d.%.*d' + #13#10,
      [TGameDemoData.demo_p[0] div 100, 2, TGameDemoData.demo_p[0] mod 100]);
    TGameSession.GameAction := ga_nothing;
    exit;
  end
  else if demoversion <> VERSION then
    I_Warning('G_DoPlayDemo(): Demo is from a partial supported game version = %d.%.*d' + #13#10,
      [TGameDemoData.demo_p[0] div 100, 2, TGameDemoData.demo_p[0] mod 100]);

  LPosition := System.PByte(TGameDemoData.demo_p);
  TDemoHeaderCodec.Read(LPosition, LProfile, false, LHeader);
  TGameDemoData.demo_p := PByteArray(LPosition);

  LSkill := skill_t(LHeader.Skill);
  LEpisode := LHeader.Episode;
  LMap := LHeader.Map;
  TGameSession.DeathMatch := LHeader.Deathmatch;
  TGameSession.RespawnParm := LHeader.Respawn;
  TGameSession.FastParm := LHeader.Fast;
  TGameSession.NoMonsters := LHeader.NoMonsters;

  TGameSession.OldCompatibilityMode := TGameSession.CompatibilityMode;
  TGameSession.CompatibilityMode := LHeader.Compatibility;

  LOldspawnrandommonsters := spawnrandommonsters;
  spawnrandommonsters := LHeader.SpawnRandomMonsters;

  if LHeader.HasSeed then
    TEngineRandomRoutines.M_SetSystemRandomSeed(LHeader.Seed)
  else
    TEngineRandomRoutines.M_SetSystemRandomSeed(0);

  TGameSession.ConsolePlayer := LHeader.ConsolePlayer;

  for LIndex := 0 to MAXPLAYERS - 1 do
    TGameSession.PlayerInGame[LIndex] := LHeader.PlayersInGame[LIndex];

  if TGameSession.PlayerInGame[1] then
  begin
    TGameSession.NetGame := true;
    TGameSession.NetDemo := true;
  end;

  TGameSession.PreparingDemoPlayback := true;
  // don't spend a lot of time in loadlevel if not singledemo
  TGameSession.Precache := TGameSession.SingleDemo; // JVAL original code: precache := false
  G_InitNew(LSkill, LEpisode, LMap);
  TGameSession.PreparingDemoPlayback := false;
  spawnrandommonsters := LOldspawnrandommonsters;  // Back to default
  TGameSession.Precache := true;
  TGameSession.UserGame := false;
  TGameSession.DemoPlayback := true;
  TInfoRoutines.Info_Init(true); // JVAL: Start thinkers

  TGameDemoData.compatibility_done := false;

end;

//==============================================================================
//
// G_TimeDemo
//
//==============================================================================
class procedure TGameDemoRoutines.G_TimeDemo(const AName: string);
begin
  TGameSession.TimingDemo := true;
  TMainRoutines.singletics := true;

  defdemoname := AName;
  TGameSession.GameAction := ga_playdemo;
end;

end.
