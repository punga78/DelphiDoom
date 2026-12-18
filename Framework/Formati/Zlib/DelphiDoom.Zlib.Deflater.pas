{******************************************************************************}
{                                                                              }
{  DelphiDoom: zlib - incremental compression                                  }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Zlib.Deflater;

{$I DelphiDoom.Zlib.inc}

interface

uses
  System.ZLib, DelphiDoom.Zlib.Intf;

type
  /// <summary>
  ///   One zlib compression stream. Not thread safe: use one per thread
  /// </summary>
  TZlibDeflater = class(TInterfacedObject, IZlibDeflater)
  private
    FStream: TZStreamRec;
    FStarted: Boolean;
  public
    destructor Destroy; override;

    /// <summary>
    ///   Initializes the stream with the given compression level
    /// </summary>
    function Start(ALevel: Integer): Integer;

    /// <summary>
    /// Runs the deflate of System.ZLib on the buffers and copies the updated pointers and totals back
    /// into ABuffers.
    /// </summary>
    /// <returns>The zlib result; ZLIB_STREAM_ERROR if the stream never started.</returns>
    function Deflate(var ABuffers: TZlibStreamBuffers; AFlush: Integer): Integer; stdcall;
  end;

implementation

{ TZlibDeflater }

destructor TZlibDeflater.Destroy;
begin
  if FStarted then
    deflateEnd(FStream);
  inherited;
end;

function TZlibDeflater.Start(ALevel: Integer): Integer;
begin
  FillChar(FStream, SizeOf(FStream), 0);
  Result := deflateInit_(FStream, ALevel, ZLIB_API_VERSION, SizeOf(FStream));
  FStarted := Result = ZLIB_OK;
end;

function TZlibDeflater.Deflate(var ABuffers: TZlibStreamBuffers;
  AFlush: Integer): Integer;
begin
  if not FStarted then
    Exit(ZLIB_STREAM_ERROR);

  FStream.next_in := ABuffers.NextIn;
  FStream.avail_in := Integer(ABuffers.AvailIn);
  FStream.next_out := ABuffers.NextOut;
  FStream.avail_out := Integer(ABuffers.AvailOut);

  // Qualified: inside this class "deflate" would resolve to the method Deflate
  Result := System.ZLib.deflate(FStream, AFlush);

  ABuffers.NextIn := FStream.next_in;
  ABuffers.AvailIn := Cardinal(FStream.avail_in);
  ABuffers.TotalIn := Cardinal(FStream.total_in);
  ABuffers.NextOut := FStream.next_out;
  ABuffers.AvailOut := Cardinal(FStream.avail_out);
  ABuffers.TotalOut := Cardinal(FStream.total_out);
end;

end.
