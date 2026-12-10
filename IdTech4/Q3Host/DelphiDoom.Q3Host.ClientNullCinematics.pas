{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III host library - the cinematics of a client without any }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Host.ClientNullCinematics;
{$I DelphiDoom.Q3Host.inc}

interface

uses
  DelphiDoom.Q3Host.Client.Intf;

type
  /// <summary>IQ3HostCinematics without a player: no file can be played</summary>
  TQ3NullCinematics = class(TInterfacedObject, IQ3HostCinematics)
  public
    /// <inheritdoc/>
    function Play(const AName: AnsiString; AX, AY, AWidth, AHeight, ASystemBits: Integer): Integer;
    /// <inheritdoc/>
    function Stop(AHandle: Integer): Integer;
    /// <inheritdoc/>
    function Run(AHandle: Integer): Integer;
    /// <inheritdoc/>
    procedure Draw(AHandle: Integer);
    /// <inheritdoc/>
    procedure SetExtents(AHandle, AX, AY, AWidth, AHeight: Integer);
  end;

implementation

uses
  DelphiDoom.Q3Host.Client.Types;

{ TQ3NullCinematics }

function TQ3NullCinematics.Play(const AName: AnsiString; AX, AY, AWidth, AHeight, ASystemBits: Integer): Integer;
begin
  Result := -1;
end;

function TQ3NullCinematics.Stop(AHandle: Integer): Integer;
begin
  Result := Q3_FMV_EOF;
end;

function TQ3NullCinematics.Run(AHandle: Integer): Integer;
begin
  Result := Q3_FMV_EOF;
end;

procedure TQ3NullCinematics.Draw(AHandle: Integer);
begin
  // no player
end;

procedure TQ3NullCinematics.SetExtents(AHandle, AX, AY, AWidth, AHeight: Integer);
begin
  // no player
end;

end.
