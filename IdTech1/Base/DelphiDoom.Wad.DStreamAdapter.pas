{******************************************************************************}
{                                                                              }
{  DelphiDoom: WAD - a TDStream of the engine seen as a TStream                }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Wad.DStreamAdapter;

interface

uses
  System.SysUtils, System.Classes, d_delphi;

type
  /// <summary>
  ///   Lets the WAD library (which reads System.Classes streams) read through the
  ///   streams of the engine: cached files and PAK entries. Read only; the
  ///   engine stream is not owned and is not closed with the adapter
  /// </summary>
  TDStreamAdapter = class(TStream)
  private
    FStream: TDStream;
  protected
    function GetSize: Int64; override;
  public
    /// <summary>
    ///   AStream is the engine stream (cached file or PAK entry) that the adapter reads through; it is not owned and
    ///   is not closed when the adapter is freed.
    /// </summary>
    constructor Create(AStream: TDStream);
    function Read(var ABuffer; ACount: Integer): Integer; override;
    function Write(const ABuffer; ACount: Integer): Integer; override;
    function Seek(const AOffset: Int64; AOrigin: TSeekOrigin): Int64; override;
  end;

implementation

const
  SReadOnly = 'The stream of the engine is read only';

{ TDStreamAdapter }

constructor TDStreamAdapter.Create(AStream: TDStream);
begin
  inherited Create;
  FStream := AStream;
end;

function TDStreamAdapter.GetSize: Int64;
begin
  Result := FStream.Size;
end;

function TDStreamAdapter.Read(var ABuffer; ACount: Integer): Integer;
begin
  Result := FStream.Read(ABuffer, ACount);
end;

function TDStreamAdapter.Write(const ABuffer; ACount: Integer): Integer;
begin
  raise EStreamError.Create(SReadOnly);
end;

function TDStreamAdapter.Seek(const AOffset: Int64; AOrigin: TSeekOrigin): Int64;
begin
  // sFromBeginning, sFromCurrent and sFromEnd have the values of TSeekOrigin
  Result := FStream.Seek(Integer(AOffset), Word(Ord(AOrigin)));
end;

end.
