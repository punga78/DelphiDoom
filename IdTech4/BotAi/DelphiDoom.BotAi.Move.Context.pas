{******************************************************************************}
{                                                                              }
{  DelphiDoom: bot AI - TBotMoveContext, what the movement code shares         }
{                                                                              }
{  The globals of code\botlib\be_ai_move.c (the library variables and          }
{  modeltypes) and what its functions call (botimport, the AAS, the            }
{  elementary actions, crandom) as one object. Based on the Quake III Arena    }
{  GPL Source Code (id Software). Copyright (C) 1999-2005 Id Software, Inc.    }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.BotAi.Move.Context;

interface

uses
  DelphiDoom.BotAi.Import.Intf, DelphiDoom.BotAi.World.Intf, DelphiDoom.BotAi.Ea.Intf, DelphiDoom.BotAi.Move.Vars,
  DelphiDoom.BotAi.Move.ModelTypes;

type
  /// <summary>The things every travel type, and the movement system, work with; it owns the variables and the model types</summary>
  TBotMoveContext = class
  strict private
    FImport: IBotImport;
    FWorld: IBotAasWorld;
    FActions: IBotElementaryActions;
    FVars: TBotMoveVars;
    FModelTypes: TBotBrushModelTypes;
    FRandom: IBotRandom;
    FDeveloper: Boolean;
  public
    /// <summary>
    ///   Takes the import, the AAS world, the elementary actions, the random generator and the developer
    ///   flag, plus the variables and the model types, which the context owns and frees. None is checked
    ///   for nil.
    /// </summary>
    constructor Create(const AImport: IBotImport; const AWorld: IBotAasWorld; const AActions: IBotElementaryActions;
      const AVars: TBotMoveVars; const AModelTypes: TBotBrushModelTypes; const ARandom: IBotRandom;
      const ADeveloper: Boolean);
    destructor Destroy; override;
    /// <summary>The import the library prints and runs commands through.</summary>
    property Import: IBotImport read FImport;
    /// <summary>The AAS world the movement queries (areas, routing, prediction, entities).</summary>
    property World: IBotAasWorld read FWorld;
    /// <summary>The elementary actions the movement sends its commands to.</summary>
    property Actions: IBotElementaryActions read FActions;
    /// <summary>
    ///   The library variables of the movement (sv_step, sv_gravity, weapon indexes ...), owned by the
    ///   context.
    /// </summary>
    property Vars: TBotMoveVars read FVars;
    /// <summary>The types of the brush models of the map (plat, bobbing, door ...), owned by the context.</summary>
    property ModelTypes: TBotBrushModelTypes read FModelTypes;
    /// <summary>bot_developer</summary>
    property Developer: Boolean read FDeveloper;
    /// <summary>crandom() of q_shared.h: <c>2.0 * (random() - 0.5)</c>, a double in [-1, 1]</summary>
    function CRandom: Double;
  end;

implementation

{ TBotMoveContext }

constructor TBotMoveContext.Create(const AImport: IBotImport; const AWorld: IBotAasWorld;
  const AActions: IBotElementaryActions; const AVars: TBotMoveVars; const AModelTypes: TBotBrushModelTypes;
  const ARandom: IBotRandom; const ADeveloper: Boolean);
begin
  inherited Create;
  FImport := AImport;
  FWorld := AWorld;
  FActions := AActions;
  FVars := AVars;
  FModelTypes := AModelTypes;
  FRandom := ARandom;
  FDeveloper := ADeveloper;
end;

destructor TBotMoveContext.Destroy;
begin
  FModelTypes.Free;
  FVars.Free;
  inherited Destroy;
end;

function TBotMoveContext.CRandom: Double;
var
  LRandom: Single;
begin
  LRandom := FRandom.NextFloat;
  // 2.0 * (random() - 0.5): the float is promoted to a double by the double literal 0.5
  Result := 2.0 * (Double(LRandom) - 0.5);
end;

end.
