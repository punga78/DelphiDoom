{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - a smoke emitter that records }
{  what it is asked                                                            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.FakeSmokeEmitter;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Mat3, DelphiDoom.Decl.Particle.Intf,
  DelphiDoom.D3Game.SmokeEmitter.Intf;

type
  /// <summary>Records the last emission and answers what the test wants</summary>
  TD3FakeSmokeEmitter = class(TInterfacedObject, ID3SmokeEmitter)
  strict private
    FAlive: Boolean;
    FEmissions: Integer;
    FOrigin: TIdVec3;
    FNames: AnsiString;
  public
    /// <summary>Remembers the name; no declaration</summary>
    function FindSmoke(const AName: AnsiString): IDeclParticle;
    /// <summary>Counts the emission and gives Alive</summary>
    function EmitSmoke(const ASmoke: IDeclParticle; const ASystemStartTime: Integer; const ADiversity: Single;
      const AOrigin: TIdVec3; const AAxis: TIdMat3): Boolean;
    /// <summary>The answer of EmitSmoke</summary>
    property Alive: Boolean read FAlive write FAlive;
    /// <summary>How many times EmitSmoke was called</summary>
    property Emissions: Integer read FEmissions;
    /// <summary>The origin of the last emission</summary>
    property Origin: TIdVec3 read FOrigin;
    /// <summary>The names looked up, each followed by a semicolon</summary>
    property Names: AnsiString read FNames;
  end;

implementation

function TD3FakeSmokeEmitter.FindSmoke(const AName: AnsiString): IDeclParticle;
begin
  FNames := FNames + AName + ';';
  Result := nil;
end;

function TD3FakeSmokeEmitter.EmitSmoke(const ASmoke: IDeclParticle; const ASystemStartTime: Integer;
  const ADiversity: Single; const AOrigin: TIdVec3; const AAxis: TIdMat3): Boolean;
begin
  Inc(FEmissions);
  FOrigin := AOrigin;
  Result := FAlive;
end;

end.
