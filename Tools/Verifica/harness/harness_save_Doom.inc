// TEMPORARY HARNESS: included at the end of the implementation of g_game.pas (Doom and Heretic)
// Issue #271: the names are the ones of the classes TGameSession, TGameRoutines and TTickState (waves of
// issue #266); the old global names stay in the {$ELSE} branches, so that the same text builds the
// executable of a tree before the move.

// G_DoSaveGameInFile is strict private: the hook of Prepara-Patch.ps1 declares this public method in TGameRoutines
class procedure TGameRoutines.HarnessDoSave(AName: string);
begin
  G_DoSaveGameInFile(AName);
end;

procedure HarnessSaveProc(const ABaseName: string; ASlot: integer);
begin
TGameRoutines.HarnessDoSave(ABaseName + '.dsg');
end;

procedure HarnessLoadProc(const AArgument: string);
begin
{$IF DECLARED(TGameRoutines)}
  TGameRoutines.G_LoadGame(AArgument);
{$ELSE}
  G_LoadGame(AArgument);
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
