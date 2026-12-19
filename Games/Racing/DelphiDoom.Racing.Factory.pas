{******************************************************************************}
{                                                                              }
{  DelphiDoom: racing library - the factory                                    }
{  Copyright (C) 1995 by Noriaworks                                            }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Racing.Factory;

{$I DelphiDoom.Racing.inc}

interface

uses
  DelphiDoom.MathCore.Intf, DelphiDoom.Racing.Types, DelphiDoom.Racing.Intf, DelphiDoom.Racing.CarSounds.Intf,
  DelphiDoom.Racing.Driver.Intf, DelphiDoom.Racing.Effects.Intf, DelphiDoom.Racing.GridAssigner.Intf,
  DelphiDoom.Racing.Ground.Intf, DelphiDoom.Racing.Particles.Intf, DelphiDoom.Racing.Physics.Intf,
  DelphiDoom.Racing.PlayerDriver.Intf, DelphiDoom.Racing.PlayerEvents.Intf,
  DelphiDoom.Racing.RaceSettings.Intf, DelphiDoom.Racing.RaceState.Intf, DelphiDoom.Racing.ScoreTable.Intf,
  DelphiDoom.Racing.Track.Intf;

type
  /// <summary>The only place that knows the classes behind the interfaces of the racing library</summary>
  TRacingFactory = class
  public
    /// <summary>The state of the race, that the game writes and the cars read</summary>
    class function CreateRaceState: IRacingRaceSettings; static;
    /// <summary>Creates the ground that tells the type of terrain under a car.</summary>
    class function CreateGround(const ARandom: IGameRandom): IRacingGround; static;
    /// <summary>Creates the track of the race.</summary>
    class function CreateTrack(const ARace: IRacingRaceState; const AGeometry: IRacingGeometry): IRacingTrack; static;
    /// <summary>Creates the particles that the cars raise on the ground.</summary>
    class function CreateParticles(const AGround: IRacingGround; const ARace: IRacingRaceState;
      const AEffects: IRacingEffects): IRacingParticles; static;
    /// <summary>Creates the car sounds.</summary>
    class function CreateCarSounds(const AEffects: IRacingEffects): IRacingCarSounds; static;
    /// <summary>Creates the physics of the cars.</summary>
    class function CreatePhysics(const ARace: IRacingRaceState; const AGround: IRacingGround;
      const AGeometry: IRacingGeometry; const AParticles: IRacingParticles;
      const ASounds: IRacingCarSounds; const ATrack: IRacingTrack): IRacingPhysics; static;
    /// <summary>Creates the driver of the cars of the computer.</summary>
    class function CreateAiDriver(const ARace: IRacingRaceState; const ATrack: IRacingTrack;
      const AGeometry: IRacingGeometry): IRacingDriver; static;
    /// <summary>Creates the driver of the car of the player.</summary>
    class function CreatePlayerDriver(const ARace: IRacingRaceState; const ATrack: IRacingTrack;
      const AComputerDriver: IRacingDriver; const AEvents: IRacingPlayerEvents): IRacingPlayerDriver; static;
    /// <summary>Creates the assigner of the cars to the starting grid.</summary>
    class function CreateGridAssigner(const ARandom: IGameRandom): IRacingGridAssigner; static;
    /// <summary>Creates the table of the best results.</summary>
    class function CreateScoreTable: IRacingScoreTable; static;
  end;

implementation

uses
  DelphiDoom.Racing.RaceState, DelphiDoom.Racing.Ground, DelphiDoom.Racing.Track, DelphiDoom.Racing.Particles,
  DelphiDoom.Racing.CarSounds, DelphiDoom.Racing.Physics, DelphiDoom.Racing.AiDriver,
  DelphiDoom.Racing.PlayerDriver, DelphiDoom.Racing.GridAssigner, DelphiDoom.Racing.ScoreTable;

{ TRacingFactory }

class function TRacingFactory.CreateRaceState: IRacingRaceSettings;
begin
  Result := TRacingRaceState.Create;
end;

class function TRacingFactory.CreateGround(const ARandom: IGameRandom): IRacingGround;
begin
  Result := TRacingGround.Create(ARandom);
end;

class function TRacingFactory.CreateTrack(const ARace: IRacingRaceState;
  const AGeometry: IRacingGeometry): IRacingTrack;
begin
  Result := TRacingTrack.Create(ARace, AGeometry);
end;

class function TRacingFactory.CreateParticles(const AGround: IRacingGround;
  const ARace: IRacingRaceState; const AEffects: IRacingEffects): IRacingParticles;
begin
  Result := TRacingParticles.Create(AGround, ARace, AEffects);
end;

class function TRacingFactory.CreateCarSounds(const AEffects: IRacingEffects): IRacingCarSounds;
begin
  Result := TRacingCarSounds.Create(AEffects);
end;

class function TRacingFactory.CreatePhysics(const ARace: IRacingRaceState; const AGround: IRacingGround;
  const AGeometry: IRacingGeometry; const AParticles: IRacingParticles;
  const ASounds: IRacingCarSounds; const ATrack: IRacingTrack): IRacingPhysics;
begin
  Result := TRacingPhysics.Create(ARace, AGround, AGeometry, AParticles, ASounds, ATrack);
end;

class function TRacingFactory.CreateAiDriver(const ARace: IRacingRaceState; const ATrack: IRacingTrack;
  const AGeometry: IRacingGeometry): IRacingDriver;
begin
  Result := TRacingAiDriver.Create(ARace, ATrack, AGeometry);
end;

class function TRacingFactory.CreatePlayerDriver(const ARace: IRacingRaceState; const ATrack: IRacingTrack;
  const AComputerDriver: IRacingDriver; const AEvents: IRacingPlayerEvents): IRacingPlayerDriver;
begin
  Result := TRacingPlayerDriver.Create(ARace, ATrack, AComputerDriver, AEvents);
end;

class function TRacingFactory.CreateGridAssigner(const ARandom: IGameRandom): IRacingGridAssigner;
begin
  Result := TRacingGridAssigner.Create(ARandom);
end;

class function TRacingFactory.CreateScoreTable: IRacingScoreTable;
begin
  Result := TRacingScoreTableStore.Create;
end;

end.
