{******************************************************************************}
{                                                                              }
{  DelphiDoom: cinematic library - a RoQ file in a stream                      }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Cinematic.StreamSource;

{$I DelphiDoom.Cinematic.inc}

interface

uses
  System.Classes,
  DelphiDoom.Cinematic.Intf,
  DelphiDoom.Cinematic.RoqSource.Intf;

type
  /// <summary>
  ///   A RoQ file read from a stream, from the position it has when the source is made. The
  ///   stream belongs to the caller
  /// </summary>
  TRoqStreamSource = class(TInterfacedObject, IRoqSource)
  strict private
    FStream: TStream;
    FStart: Int64;
    function GetSize: Int64;
    function GetPosition: Int64;
  public
    /// <summary>
    /// Creates a source over a stream, taking its current position as the start of the file; the stream
    /// stays the caller's.
    /// </summary>
    constructor Create(const AStream: TStream);
    /// <summary>
    /// Reads up to ACount bytes from the stream.
    /// </summary>
    /// <returns>The bytes read, fewer at the end of the stream.</returns>
    function Read(var ABuffer; ACount: Integer): Integer;
    /// <summary>
    /// Moves to a position counted from where the source started.
    /// </summary>
    procedure Seek(APosition: Int64);
  end;

implementation

{ TRoqStreamSource }

constructor TRoqStreamSource.Create(const AStream: TStream);
begin
  inherited Create;
  FStream := AStream;
  FStart := AStream.Position;
end;

function TRoqStreamSource.GetSize: Int64;
begin
  Result := FStream.Size - FStart;
end;

function TRoqStreamSource.GetPosition: Int64;
begin
  Result := FStream.Position - FStart;
end;

function TRoqStreamSource.Read(var ABuffer; ACount: Integer): Integer;
begin
  Result := FStream.Read(ABuffer, ACount);
end;

procedure TRoqStreamSource.Seek(APosition: Int64);
begin
  FStream.Position := FStart + APosition;
end;

end.
