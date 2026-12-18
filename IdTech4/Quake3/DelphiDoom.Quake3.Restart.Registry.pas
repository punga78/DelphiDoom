{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - the registry of the services that restart   }
{                                                                              }
{  The order of CL_Vid_Restart_f and CL_StartHunkUsers (cl_main.c). Based on   }
{  the Quake III Arena GPL Source Code (id Software). Copyright (C)            }
{  1999-2005 Id Software, Inc. This unit is derived from the Quake III Arena   }
{  source code and is therefore available under the GNU General Public         }
{  License, version 2 or (at your option) any later version.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.Restart.Registry;
{$I DelphiDoom.Quake3.inc}

interface

uses
  System.SysUtils, DelphiDoom.Quake3.Restart.Intf;

type
  /// <summary>
  ///   IQ3RestartRegistry: one service for each stage, with how many times each was shut down and started. A service
  ///   that raises stops the sequence (the Com_Error of the C); the counter of that service has already moved
  /// </summary>
  TQ3RestartRegistry = class(TInterfacedObject, IQ3RestartRegistry)
  strict private
    const
      STARTUP_ORDER: array[0..4] of TQ3RestartStage = (TQ3RestartStage.FileSystem, TQ3RestartStage.Renderer,
        TQ3RestartStage.Sound, TQ3RestartStage.Ui, TQ3RestartStage.ClientGame);
    var
      FServices: array[TQ3RestartStage] of IQ3Restartable;
      FShutdowns: array[TQ3RestartStage] of Integer;
      FStartups: array[TQ3RestartStage] of Integer;
  public
    /// <summary>IQ3RestartRegistry.Add</summary>
    procedure Add(AStage: TQ3RestartStage; const AService: IQ3Restartable);
    /// <summary>IQ3RestartRegistry.Has</summary>
    function Has(AStage: TQ3RestartStage): Boolean;
    /// <summary>IQ3RestartRegistry.Shutdown</summary>
    procedure Shutdown(AStages: TQ3RestartStages);
    /// <summary>IQ3RestartRegistry.Startup</summary>
    procedure Startup(AStages: TQ3RestartStages);
    /// <summary>IQ3RestartRegistry.Shutdowns</summary>
    function Shutdowns(AStage: TQ3RestartStage): Integer;
    /// <summary>IQ3RestartRegistry.Startups</summary>
    function Startups(AStage: TQ3RestartStage): Integer;
    /// <summary>IQ3RestartRegistry.Clear</summary>
    procedure Clear;
  end;

implementation

resourcestring
  SStageTaken = 'The restart stage %d has a service already';

procedure TQ3RestartRegistry.Add(AStage: TQ3RestartStage; const AService: IQ3Restartable);
begin
  if not Assigned(AService) then
    raise EArgumentNilException.Create('AService');
  if Assigned(FServices[AStage]) then
    raise EArgumentException.CreateFmt(SStageTaken, [Ord(AStage)]);
  FServices[AStage] := AService;
end;

function TQ3RestartRegistry.Has(AStage: TQ3RestartStage): Boolean;
begin
  Result := Assigned(FServices[AStage]);
end;

procedure TQ3RestartRegistry.Shutdown(AStages: TQ3RestartStages);
var
  LStage: TQ3RestartStage;
begin
  for LStage := Low(TQ3RestartStage) to High(TQ3RestartStage) do
    if (LStage in AStages) and Assigned(FServices[LStage]) then
    begin
      Inc(FShutdowns[LStage]);
      FServices[LStage].Shutdown;
    end;
end;

procedure TQ3RestartRegistry.Startup(AStages: TQ3RestartStages);
var
  LStage: TQ3RestartStage;
begin
  for LStage in STARTUP_ORDER do
    if (LStage in AStages) and Assigned(FServices[LStage]) then
    begin
      Inc(FStartups[LStage]);
      FServices[LStage].Startup;
    end;
end;

function TQ3RestartRegistry.Shutdowns(AStage: TQ3RestartStage): Integer;
begin
  Result := FShutdowns[AStage];
end;

function TQ3RestartRegistry.Startups(AStage: TQ3RestartStage): Integer;
begin
  Result := FStartups[AStage];
end;

procedure TQ3RestartRegistry.Clear;
var
  LStage: TQ3RestartStage;
begin
  for LStage := Low(TQ3RestartStage) to High(TQ3RestartStage) do
    FServices[LStage] := nil;
end;

end.
