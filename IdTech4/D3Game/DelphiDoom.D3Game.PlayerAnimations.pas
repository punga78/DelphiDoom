{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the factory of the player animations      }
{                                                                              }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later. The cvar g_playerScript is of this port (the original   }
{  always runs the script of the player); it is on by default.                 }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.PlayerAnimations;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.Console.CVar.Intf, DelphiDoom.D3Game.Intf, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Animation.Intf,
  DelphiDoom.D3Game.PlayerAnimation.Intf, DelphiDoom.D3Game.PlayerAnimations.Intf;

type
  /// <summary>
  ///   Gives the player its animator and its script when <c>g_playerScript</c> is on. The cvar is not in the
  ///   original, where the player always has them: it is on by default, as in the original. With it off the player has
  ///   no animator, no script and no combat model (the shots go through it) and the random sequence of the game is
  ///   another one (the animations draw numbers of the game).
  /// </summary>
  TD3PlayerAnimations = class(TInterfacedObject, ID3PlayerAnimations)
  strict private
    FSystem: ICVarSystem;
    FAnimation: ID3Animation;
    [unsafe] FGame: ID3EntityGame;
  public
    /// <summary>The name of the cvar</summary>
    const CVarName = 'g_playerScript';
    /// <summary>Registers <c>g_playerScript</c> (1); the game is not owned</summary>
    constructor Create(const ASystem: ICVarSystem; const AAnimation: ID3Animation; const AGame: ID3EntityGame);
    /// <inheritdoc/>
    function CreateAnimation: ID3PlayerAnimation;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Console.CVar.Types, DelphiDoom.Console.CVar.Variable, DelphiDoom.D3Game.ActorScripts.Intf,
  DelphiDoom.D3Game.PlayerAnimation;

constructor TD3PlayerAnimations.Create(const ASystem: ICVarSystem; const AAnimation: ID3Animation;
  const AGame: ID3EntityGame);
begin
  inherited Create;
  if not Assigned(ASystem) then
    raise EArgumentNilException.Create('ASystem');
  if not Assigned(AAnimation) then
    raise EArgumentNilException.Create('AAnimation');
  if not Assigned(AGame) then
    raise EArgumentNilException.Create('AGame');
  FSystem := ASystem;
  FAnimation := AAnimation;
  FGame := AGame;
  FSystem.Register(TCVarDefinition.Create(CVarName, '1', CVAR_GAME or CVAR_BOOL,
    'port only: the player has the animator of its model and runs object player of ai_player.script'));
end;

function TD3PlayerAnimations.CreateAnimation: ID3PlayerAnimation;
var
  LVariable: TCVar;
  LGame: ID3EntityGame;
  LScripts: ID3ActorScripts;
  LObjects: ID3ScriptObjects;
  LLinks: TD3PlayerAnimationLinks;
begin
  Result := nil;
  LVariable := FSystem.Find(CVarName);
  if not (Assigned(LVariable) and LVariable.GetBool) then
    Exit;
  LGame := FGame;
  LScripts := LGame.GetActorScripts;
  LObjects := LGame.GetScriptObjects;
  if not (Assigned(LScripts) and Assigned(LObjects)) then
    Exit;
  LLinks.Time :=
    function: Integer
    begin
      Result := LGame.GetTime;
    end;
  LLinks.RandomInt :=
    function(AMax: Integer): Integer
    begin
      Result := LGame.RandomInt(AMax);
    end;
  LLinks.RandomFloat :=
    function: Single
    begin
      Result := LGame.RandomFloat;
    end;
  LLinks.Warning :=
    procedure(AText: AnsiString)
    begin
      LGame.Warning(AText);
    end;
  Result := TD3PlayerAnimation.Create(FAnimation, LScripts, LObjects, LLinks);
end;

end.
