// TEMPORARY HARNESS: included at the end of the implementation of IdTech1\Hexen\g_game.pas
// A Hexen savegame is a slot: the real path (ga_savegame -> G_DoSaveGame -> SV_SaveGame) writes the
// files hex<slot>00.hxs, hex<slot><map>.hxs ... under HEXNDATA. -hload takes the slot number.
// Issue #271: names of the classes (waves of issue #266), the old global names in the {$ELSE} branches.

procedure HarnessSaveProc(const ABaseName: string; ASlot: integer);
begin
{$IF DECLARED(TGameSessionData)}
  TGameSessionData.savegameslot := ASlot;
{$ELSE}
  savegameslot := ASlot;
{$IFEND}
  savedescription := 'harness';
{$IF DECLARED(TGameSession)}
  TGameSession.GameAction := ga_savegame;
{$ELSE}
  gameaction := ga_savegame;
{$IFEND}
end;

procedure HarnessLoadProc(const AArgument: string);
begin
{$IF DECLARED(TGameRoutines)}
  TGameRoutines.G_LoadGame(HarnessToInteger(AArgument));
{$ELSE}
  G_LoadGame(HarnessToInteger(AArgument));
{$IFEND}
end;

procedure HarnessSaveCheck;
begin
{$IF DECLARED(TGameSession)}
  HarnessTick(TGameSession.GameTic, TTickState.LevelTime, HarnessSaveProc, HarnessLoadProc);
{$ELSE}
  HarnessTick(gametic, leveltime, HarnessSaveProc, HarnessLoadProc);
{$IFEND}
end;
