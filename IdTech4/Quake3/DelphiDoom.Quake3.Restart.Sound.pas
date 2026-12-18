{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - the sound as a service that restarts        }
{                                                                              }
{  S_Shutdown and S_Init (snd_dma.c) as CL_Snd_Restart_f calls them. Based on  }
{  the Quake III Arena GPL Source Code (id Software). Copyright (C)            }
{  1999-2005 Id Software, Inc. This unit is derived from the Quake III Arena   }
{  source code and is therefore available under the GNU General Public         }
{  License, version 2 or (at your option) any later version.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.Restart.Sound;
{$I DelphiDoom.Quake3.inc}

interface

uses
  System.SysUtils, DelphiDoom.Quake3.Sound.Intf, DelphiDoom.Quake3.Restart.Intf;

type
  /// <summary>
  ///   The sound of the client closes its output and opens it again on the same object (the sounds that were
  ///   registered stay, as s_knownSfx in the C); after Startup it is muted until a level begins
  /// </summary>
  TQ3SoundRestart = class(TInterfacedObject, IQ3Restartable)
  strict private
    FSound: IQ3ClientSound;
  public
    /// <summary>EArgumentNilException without the sound</summary>
    constructor Create(const ASound: IQ3ClientSound);
    /// <summary>S_Shutdown</summary>
    procedure Shutdown;
    /// <summary>S_Init</summary>
    procedure Startup;
  end;

implementation

constructor TQ3SoundRestart.Create(const ASound: IQ3ClientSound);
begin
  inherited Create;
  if not Assigned(ASound) then
    raise EArgumentNilException.Create('ASound');
  FSound := ASound;
end;

procedure TQ3SoundRestart.Shutdown;
begin
  FSound.Shutdown;
end;

procedure TQ3SoundRestart.Startup;
begin
  FSound.Startup;
end;

end.
