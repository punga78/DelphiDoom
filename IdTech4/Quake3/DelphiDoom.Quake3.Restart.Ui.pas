{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - ui as a service that restarts               }
{                                                                              }
{  CL_ShutdownUI and CL_InitUI (cl_ui.c) as CL_Vid_Restart_f calls them.       }
{  Based on the Quake III Arena GPL Source Code (id Software). Copyright (C)   }
{  1999-2005 Id Software, Inc. This unit is derived from the Quake III Arena   }
{  source code and is therefore available under the GNU General Public         }
{  License, version 2 or (at your option) any later version.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.Restart.Ui;
{$I DelphiDoom.Quake3.inc}

interface

uses
  System.SysUtils, DelphiDoom.Q3Host.ClientUi.Intf, DelphiDoom.Quake3.Restart.Intf;

type
  /// <summary>
  ///   The menus of ui stop (the key catcher of ui goes) and start on the same object; UI_INIT is told the game is
  ///   loading only between the connection and the first snapshot, as in CL_InitUI
  /// </summary>
  TQ3UiRestart = class(TInterfacedObject, IQ3Restartable)
  strict private
    FUi: IQ3ClientUi;
    FClient: IQ3RestartClient;
  public
    /// <summary>EArgumentNilException without the ui or the client</summary>
    constructor Create(const AUi: IQ3ClientUi; const AClient: IQ3RestartClient);
    /// <summary>CL_ShutdownUI</summary>
    procedure Shutdown;
    /// <summary>CL_InitUI</summary>
    procedure Startup;
  end;

implementation

constructor TQ3UiRestart.Create(const AUi: IQ3ClientUi; const AClient: IQ3RestartClient);
begin
  inherited Create;
  if not Assigned(AUi) then
    raise EArgumentNilException.Create('AUi');
  if not Assigned(AClient) then
    raise EArgumentNilException.Create('AClient');
  FUi := AUi;
  FClient := AClient;
end;

procedure TQ3UiRestart.Shutdown;
begin
  FUi.Stop;
end;

procedure TQ3UiRestart.Startup;
begin
  FUi.Start(FClient.IsLoading);
end;

end.
