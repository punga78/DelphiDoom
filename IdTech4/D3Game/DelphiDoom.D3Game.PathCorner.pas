{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idPathCorner                                    }
{                                                                              }
{  Port of Doom 3 (id Software): game\Misc.h, Misc.cpp (idPathCorner).         }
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
unit DelphiDoom.D3Game.PathCorner;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.DoomScript.EventRegistry, DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.ClassSystem,
  DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Local;

type
  /// <summary>
  ///   idPathCorner: a point of a path, with nothing of its own but the choice of the next one among its targets
  ///   (<c>randomPath</c>). The debug drawing of the original is not ported (no renderer).
  /// </summary>
  TD3PathCorner = class(TD3Entity)
  strict private
    procedure EventRandomPath;
  public
    /// <summary>The <c>EVENT</c> lines: <c>randomPath</c></summary>
    class procedure DeclareEvents(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry); static;
    /// <summary>
    ///   Declares <c>idPathCorner</c> (superclass <c>idEntity</c>); call it before <c>TD3ClassSystem.Init</c>. Its
    ///   spawn is the one of <c>idEntity</c>.
    /// </summary>
    class procedure Declare(const AClasses: TD3ClassSystem; const ARegistry: TDoomScriptEventRegistry;
      const AGame: TD3GameLocal); static;
    /// <summary>
    ///   idPathCorner::RandomPath: one of the targets of <c>ASource</c> that are path corners and are not
    ///   <c>AIgnore</c>, nil if there is none. A random number is drawn only if there is at least one.
    /// </summary>
    class function RandomPath(const ASource, AIgnore: TD3Entity; const AGame: ID3EntityGame): TD3PathCorner; static;
  end;

implementation

uses
  DelphiDoom.DoomScript.Types, DelphiDoom.DoomScript.EventDef, DelphiDoom.D3Game.Intf,
  DelphiDoom.D3Game.Types;

const
  SPathCornerClass = 'idPathCorner';
  SRandomPathEvent = 'randomPath';

class procedure TD3PathCorner.Declare(const AClasses: TD3ClassSystem; const ARegistry: TDoomScriptEventRegistry;
  const AGame: TD3GameLocal);
var
  LGame: TD3GameLocal;
begin
  LGame := AGame;
  DeclareEvents(AClasses.Declare(SPathCornerClass, D3_ENTITY_CLASS_NAME,
    function: TD3Class
    begin
      Result := TD3PathCorner.Create(LGame, LGame);
    end, TD3Entity.SpawnClass), ARegistry);
end;

class procedure TD3PathCorner.DeclareEvents(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry);
begin
  AType.AddEvent(ARegistry.Define(SRandomPathEvent, '', 'e'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3PathCorner(ATarget).EventRandomPath;
    end);
end;

class function TD3PathCorner.RandomPath(const ASource, AIgnore: TD3Entity;
  const AGame: ID3EntityGame): TD3PathCorner;
var
  LIndex: Integer;
  LCount: Integer;
  LEntity: TD3Entity;
  LPaths: TArray<TD3PathCorner>;
begin
  SetLength(LPaths, ASource.NumTargets);
  LCount := 0;
  for LIndex := 0 to ASource.NumTargets - 1 do
  begin
    LEntity := ASource.GetTarget(LIndex);
    if Assigned(LEntity) and (LEntity <> AIgnore) and (LEntity is TD3PathCorner) then
    begin
      LPaths[LCount] := TD3PathCorner(LEntity);
      Inc(LCount);
    end;
  end;
  if LCount = 0 then
    Exit(nil);
  Result := LPaths[AGame.RandomInt(LCount)];
end;

procedure TD3PathCorner.EventRandomPath;
var
  LThreads: ID3ScriptThreads;
  LPath: TD3PathCorner;
begin
  LPath := RandomPath(Self, nil, Game);
  LThreads := Game.GetScriptThreads;
  if not Assigned(LThreads) then
    Exit;
  if Assigned(LPath) then
    LThreads.ReturnEntity(LPath.EntityNumber)
  else
    LThreads.ReturnEntity(-1);
end;

end.
