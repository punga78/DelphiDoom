// TEMPORARY HARNESS: included at the end of the implementation of IdTech1\Strife\g_game.pas
// A Strife savegame is a directory: G_DoSaveGame(path) writes <path>\<gamemap> and <path>\current.
// -hload takes the path of the map file (e.g. hsave_lt_1000\2).
// Issue #271: names of the classes (waves of issue #266), the old global names in the {$ELSE} branches.

// G_DoSaveGame is strict private: the hook of Prepara-Patch.ps1 declares this public method in TGameRoutines
class procedure TGameRoutines.HarnessDoSave(AName: string);
begin
  G_DoSaveGame(AName);
end;

procedure HarnessDoSaveDirectory(const APath: string);
begin
TGameRoutines.HarnessDoSave(APath);
end;

procedure HarnessSaveProc(const ABaseName: string; ASlot: integer);
begin
  HarnessSaveDirectory('h' + ABaseName, HarnessDoSaveDirectory);
end;

procedure HarnessLoadProc(const AArgument: string);
begin
  loadpath := AArgument;
{$IF DECLARED(TGameSession)}
  TGameSession.GameAction := ga_loadgame;
{$ELSE}
  gameaction := ga_loadgame;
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
