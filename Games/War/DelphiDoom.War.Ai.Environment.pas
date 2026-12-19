{******************************************************************************}
{                                                                              }
{  DelphiDoom: war library - what the commands of the AI see                    }
{                                                                              }
{  Port of war1 (acoto87/war1), war_ai.c (the WarContext and WarPlayerInfo      }
{  that the wai_execute* functions receive; logWarning), (c) 2019 Alejandro    }
{  Coto Gutierrez, zlib License (see Games\War\LICENSE-war1.txt). This is an    }
{  altered version, not the original.                                          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.War.Ai.Environment;

{$I DelphiDoom.War.inc}

interface

uses
  DelphiDoom.War.Model.Context, DelphiDoom.War.Model.World;

type
  /// <summary>
  ///   The world, the player the AI plays and the warnings it gives (logWarning of the original: a counter and the last
  ///   text, the model has no log). One per computer player
  /// </summary>
  TWarAiEnvironment = class
  strict private
    FWorld: TWarModelWorld;
    FPlayerIndex: Integer;
    FWarnings: Integer;
    FLastWarning: string;
    function GetPlayer: PWarPlayerInfo;
  public
    /// <summary>Creates the environment that a computer player uses to act on the world.</summary>
    constructor Create(const AWorld: TWarModelWorld; APlayerIndex: Integer);
    /// <summary>Records a warning raised while a command was running.</summary>
    procedure Warn(const AMessage: string);
    /// <summary>World the computer player acts on.</summary>
    property World: TWarModelWorld read FWorld;
    /// <summary>Index of the player controlled by the computer.</summary>
    property PlayerIndex: Integer read FPlayerIndex;
    /// <summary>Player record of the controlled player.</summary>
    property Player: PWarPlayerInfo read GetPlayer;
    /// <summary>Number of warnings recorded so far.</summary>
    property Warnings: Integer read FWarnings;
    /// <summary>Text of the most recent warning.</summary>
    property LastWarning: string read FLastWarning;
  end;

implementation

{ TWarAiEnvironment }

constructor TWarAiEnvironment.Create(const AWorld: TWarModelWorld; APlayerIndex: Integer);
begin
  inherited Create;
  FWorld := AWorld;
  FPlayerIndex := APlayerIndex;
end;

function TWarAiEnvironment.GetPlayer: PWarPlayerInfo;
begin
  Result := FWorld.Context.Players[FPlayerIndex];
end;

procedure TWarAiEnvironment.Warn(const AMessage: string);
begin
  Inc(FWarnings);
  FLastWarning := AMessage;
end;

end.
