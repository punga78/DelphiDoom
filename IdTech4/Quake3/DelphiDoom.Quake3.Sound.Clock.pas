{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - the time of the sound system                }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.Sound.Clock;
{$I DelphiDoom.Quake3.inc}

interface

uses
  DelphiDoom.Quake3.Clock.Intf, DelphiDoom.Quake3.Sound.Intf;

type
  /// <summary>Com_Milliseconds from the clock of the program and cls.framecount counted here</summary>
  TQ3ClientSoundClock = class(TInterfacedObject, IQ3ClientSoundClock)
  strict private
    FClock: IQ3Clock;
    FFrameCount: Integer;
  public
    /// <summary>The clock of the program</summary>
    constructor Create(const AClock: IQ3Clock);
    /// <inheritdoc/>
    function GetMilliseconds: Integer;
    /// <inheritdoc/>
    function GetFrameCount: Integer;
    /// <inheritdoc/>
    procedure NextFrame;
  end;

implementation

uses
  System.SysUtils;

{ TQ3ClientSoundClock }

constructor TQ3ClientSoundClock.Create(const AClock: IQ3Clock);
begin
  inherited Create;
  if not Assigned(AClock) then
    raise EArgumentNilException.Create('AClock');
  FClock := AClock;
end;

function TQ3ClientSoundClock.GetMilliseconds: Integer;
begin
  Result := FClock.Milliseconds;
end;

function TQ3ClientSoundClock.GetFrameCount: Integer;
begin
  Result := FFrameCount;
end;

procedure TQ3ClientSoundClock.NextFrame;
begin
  Inc(FFrameCount);
end;

end.
