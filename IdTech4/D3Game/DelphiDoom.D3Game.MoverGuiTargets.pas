{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the gui targets of a mover                }
{                                                                              }
{  Port of Doom 3 (id Software): game\Mover.h, Mover.cpp (guiTargets,         }
{  FindGuiTargets and SetGuiState of idMover and idMover_Binary, which the     }
{  original writes twice) and gameLocal.GetTargets.                            }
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
unit DelphiDoom.D3Game.MoverGuiTargets;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.Scanner.IdDict, DelphiDoom.D3Game.Entity;

const
  /// <summary>guiBinaryMoverStates[ MOVER_POS1 ]</summary>
  D3_GUI_MOVER_POS1: AnsiString = '1';
  /// <summary>guiBinaryMoverStates[ MOVER_POS2 ]</summary>
  D3_GUI_MOVER_POS2: AnsiString = '2';
  /// <summary>guiBinaryMoverStates[ MOVER_1TO2 ]</summary>
  D3_GUI_MOVER_1TO2: AnsiString = '3';
  /// <summary>guiBinaryMoverStates[ MOVER_2TO1 ]</summary>
  D3_GUI_MOVER_2TO1: AnsiString = '4';
  /// <summary>The state key the movers write in the guis</summary>
  D3_GUI_MOVE_STATE: AnsiString = 'movestate';

type
  /// <summary>
  ///   guiTargets of idMover and idMover_Binary: the entities named by the <c>guiTarget</c> keys, whose guis show the
  ///   state of the mover. They are not saved: the restore populates the map again, and the spawn finds them again
  ///   from the same keys.
  /// </summary>
  TD3MoverGuiTargets = class
  strict private
    FGame: ID3EntityGame;
    FTargets: TList<TD3EntityPtr>;
  public
    /// <summary>The game of the mover (not owned). EArgumentNilException when it is nil</summary>
    constructor Create(const AGame: ID3EntityGame);
    destructor Destroy; override;
    /// <summary>
    ///   FindGuiTargets: gameLocal.GetTargets( spawnArgs, guiTargets, "guiTarget" ), the entities of every key that
    ///   starts with <c>guiTarget</c> (case ignored), in the order of the keys; the names of no entity are skipped.
    ///   EArgumentNilException when the arguments are nil
    /// </summary>
    procedure Find(const ASpawnArgs: TIdDict);
    /// <summary>
    ///   SetGuiState: the state in every gui of every target that is still there (SetStateString and StateChanged at
    ///   the time of the game); a target without a gui is skipped
    /// </summary>
    procedure SetGuiState(const AKey, AValue: AnsiString);
    /// <summary>guiTargets.Num()</summary>
    function Count: Integer;
    /// <summary>The target of that index, nil if it is gone</summary>
    function GetTarget(const AIndex: Integer): TD3Entity;
  end;

implementation

uses
  System.SysUtils, System.AnsiStrings;

const
  SGuiTargetPrefix: AnsiString = 'guiTarget';

constructor TD3MoverGuiTargets.Create(const AGame: ID3EntityGame);
begin
  inherited Create;
  if not Assigned(AGame) then
    raise EArgumentNilException.Create('AGame');
  FGame := AGame;
  FTargets := TList<TD3EntityPtr>.Create;
end;

destructor TD3MoverGuiTargets.Destroy;
begin
  FTargets.Free;
  FGame := nil;
  inherited Destroy;
end;

procedure TD3MoverGuiTargets.Find(const ASpawnArgs: TIdDict);
var
  LIndex: Integer;
  LKeyValue: TIdKeyValue;
  LEntity: TD3Entity;
begin
  if not Assigned(ASpawnArgs) then
    raise EArgumentNilException.Create('ASpawnArgs');
  FTargets.Clear;
  for LIndex := 0 to ASpawnArgs.GetNumKeyVals - 1 do
  begin
    if not ASpawnArgs.TryGetKeyVal(LIndex, LKeyValue) then
      Continue;
    if System.AnsiStrings.AnsiStrLIComp(PAnsiChar(LKeyValue.Key), PAnsiChar(SGuiTargetPrefix),
      Length(SGuiTargetPrefix)) <> 0 then
      Continue;
    LEntity := FGame.FindEntity(LKeyValue.Value);
    if Assigned(LEntity) then
      FTargets.Add(TD3EntityPtr.Make(FGame, LEntity));
  end;
end;

procedure TD3MoverGuiTargets.SetGuiState(const AKey, AValue: AnsiString);
var
  LIndex: Integer;
  LEntity: TD3Entity;
begin
  for LIndex := 0 to FTargets.Count - 1 do
  begin
    LEntity := FTargets[LIndex].GetEntity(FGame);
    // UpdateVisuals of the original: the presenter compares the parameters at every frame
    if Assigned(LEntity) and Assigned(LEntity.Guis) then
      LEntity.Guis.SetState(AKey, AValue, FGame.GetTime);
  end;
end;

function TD3MoverGuiTargets.Count: Integer;
begin
  Result := FTargets.Count;
end;

function TD3MoverGuiTargets.GetTarget(const AIndex: Integer): TD3Entity;
begin
  Result := FTargets[AIndex].GetEntity(FGame);
end;

end.
