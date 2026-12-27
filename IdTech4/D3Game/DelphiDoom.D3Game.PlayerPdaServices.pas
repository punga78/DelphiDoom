{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the services of the PDA of the player     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.PlayerPdaServices;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.Decl.Intf, DelphiDoom.Console.CVar.Intf, DelphiDoom.D3Game.PlayerPda.Intf;

type
  /// <summary>The services of the PDA over the declaration manager and the cvars (<c>ui_name</c>)</summary>
  TD3PlayerPdaServices = class(TInterfacedObject, ID3PlayerPdaServices)
  strict private
    FDecls: IDeclFinder;
    FCVars: ICVarSystem;
  public
    /// <summary>Over the declarations and the cvars (either may be nil: no PDA, an empty name)</summary>
    constructor Create(const ADecls: IDeclFinder; const ACVars: ICVarSystem);
    /// <inheritdoc/>
    function GetDecls: IDeclFinder;
    /// <inheritdoc/>
    function GetPlayerName: AnsiString;
  end;

implementation

uses
  DelphiDoom.Console.CVar.Variable;

const
  SPlayerNameCVar = 'ui_name';

constructor TD3PlayerPdaServices.Create(const ADecls: IDeclFinder; const ACVars: ICVarSystem);
begin
  inherited Create;
  FDecls := ADecls;
  FCVars := ACVars;
end;

function TD3PlayerPdaServices.GetDecls: IDeclFinder;
begin
  Result := FDecls;
end;

function TD3PlayerPdaServices.GetPlayerName: AnsiString;
var
  LVariable: TCVar;
begin
  Result := '';
  if not Assigned(FCVars) then
    Exit;
  // GetCVarString: empty for a cvar that is not there
  LVariable := FCVars.Find(SPlayerNameCVar);
  if Assigned(LVariable) then
    Result := LVariable.GetString;
end;

end.
