{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III host library - the sound of a client that has none    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Host.ClientNullSound;
{$I DelphiDoom.Q3Host.inc}

interface

uses
  DelphiDoom.Q3Host.Client.Types, DelphiDoom.Q3Host.Client.Intf;

type
  /// <summary>IQ3HostSound without a device: every sound has the handle 0 and nothing plays</summary>
  TQ3NullSound = class(TInterfacedObject, IQ3HostSound)
  public
    /// <inheritdoc/>
    function RegisterSound(const AName: AnsiString; ACompressed: Boolean): Integer;
    /// <inheritdoc/>
    procedure StartSound(AOrigin: PQ3HostVec3; AEntityNumber, AEntityChannel, ASfx: Integer);
    /// <inheritdoc/>
    procedure StartLocalSound(ASfx, AChannelNumber: Integer);
    /// <inheritdoc/>
    procedure ClearLoopingSounds(AKillAll: Boolean);
    /// <inheritdoc/>
    procedure AddLoopingSound(AEntityNumber: Integer; const AOrigin, AVelocity: TQ3HostVec3; ASfx: Integer);
    /// <inheritdoc/>
    procedure AddRealLoopingSound(AEntityNumber: Integer; const AOrigin, AVelocity: TQ3HostVec3; ASfx: Integer);
    /// <inheritdoc/>
    procedure StopLoopingSound(AEntityNumber: Integer);
    /// <inheritdoc/>
    procedure UpdateEntityPosition(AEntityNumber: Integer; const AOrigin: TQ3HostVec3);
    /// <inheritdoc/>
    procedure Respatialize(AEntityNumber: Integer; const AHead: TQ3HostVec3; const AAxis: TQ3HostAxis;
      AInWater: Integer);
    /// <inheritdoc/>
    procedure StartBackgroundTrack(const AIntro, ALoop: AnsiString);
    /// <inheritdoc/>
    procedure StopBackgroundTrack;
  end;

implementation

{ TQ3NullSound }

function TQ3NullSound.RegisterSound(const AName: AnsiString; ACompressed: Boolean): Integer;
begin
  Result := 0;
end;

procedure TQ3NullSound.StartSound(AOrigin: PQ3HostVec3; AEntityNumber, AEntityChannel, ASfx: Integer);
begin
  // no device
end;

procedure TQ3NullSound.StartLocalSound(ASfx, AChannelNumber: Integer);
begin
  // no device
end;

procedure TQ3NullSound.ClearLoopingSounds(AKillAll: Boolean);
begin
  // no device
end;

procedure TQ3NullSound.AddLoopingSound(AEntityNumber: Integer; const AOrigin, AVelocity: TQ3HostVec3;
  ASfx: Integer);
begin
  // no device
end;

procedure TQ3NullSound.AddRealLoopingSound(AEntityNumber: Integer; const AOrigin, AVelocity: TQ3HostVec3;
  ASfx: Integer);
begin
  // no device
end;

procedure TQ3NullSound.StopLoopingSound(AEntityNumber: Integer);
begin
  // no device
end;

procedure TQ3NullSound.UpdateEntityPosition(AEntityNumber: Integer; const AOrigin: TQ3HostVec3);
begin
  // no device
end;

procedure TQ3NullSound.Respatialize(AEntityNumber: Integer; const AHead: TQ3HostVec3; const AAxis: TQ3HostAxis;
  AInWater: Integer);
begin
  // no device
end;

procedure TQ3NullSound.StartBackgroundTrack(const AIntro, ALoop: AnsiString);
begin
  // no device
end;

procedure TQ3NullSound.StopBackgroundTrack;
begin
  // no device
end;

end.
