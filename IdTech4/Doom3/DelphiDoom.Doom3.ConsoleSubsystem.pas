{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 headless program - the cmd and cvar systems of the       }
{  life cycle                                                                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.ConsoleSubsystem;

{$I DelphiDoom.Doom3.inc}

interface

uses
  DelphiDoom.Console.IdTech4.Factory, DelphiDoom.D3Host.Lifecycle.Intf;

type
  /// <summary>
  ///   The cmd and cvar systems of the id Tech 4 console as one subsystem (they are started and stopped together).
  ///   The console is not owned.
  /// </summary>
  TD3ConsoleSubsystem = class(TInterfacedObject, ID3Subsystem)
  strict private
    FConsole: TIdTech4Console;
  public
    /// <summary>Over a console that is not owned</summary>
    constructor Create(const AConsole: TIdTech4Console);
    /// <summary><c>idCmdSystem::Init</c> and <c>idCVarSystem::Init</c></summary>
    procedure Init;
    /// <summary><c>Shutdown</c> of both systems</summary>
    procedure Shutdown;
  end;

implementation

constructor TD3ConsoleSubsystem.Create(const AConsole: TIdTech4Console);
begin
  inherited Create;
  FConsole := AConsole;
end;

procedure TD3ConsoleSubsystem.Init;
begin
  FConsole.Init;
end;

procedure TD3ConsoleSubsystem.Shutdown;
begin
  FConsole.Shutdown;
end;

end.
