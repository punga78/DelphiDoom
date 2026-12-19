{******************************************************************************}
{                                                                              }
{  DelphiDoom: JPEG - implementation of IJpeg                                  }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Jpeg.Engine;

interface

uses
  DelphiDoom.Jpeg.Intf;

type
  /// <summary>
  ///   Stateless implementation of IJpeg: every call uses its own decoder or
  ///   encoder, so one instance can be used by several threads. No exception
  ///   leaves a method: it is turned into a result code
  /// </summary>
  TJpegEngine = class(TInterfacedObject, IJpeg)
  private
    class function ResultOfException(AException: TObject): Integer; static;
  public
    /// <summary>
    /// Version of the decoder, as a zero-terminated ANSI string owned by the DLL.
    /// </summary>
    function GetVersion: PAnsiChar; stdcall;
    /// <summary>
    /// Reads width, height and component count; on failure AInfo is zeroed and a DDJPEG error code
    /// returned.
    /// </summary>
    /// <remarks>No exception leaves the call: out of memory maps to DDJPEG_ERR_MEMORY, anything else to
    /// DDJPEG_ERR_INTERNAL.</remarks>
    function GetInfo(ASource: Pointer; ASourceSize: Cardinal;
      out AInfo: TJpegInfo): Integer; stdcall;
    /// <summary>
    /// Decodes the stream into ADest, which holds ADestSize bytes; returns a DDJPEG code and never
    /// raises.
    /// </summary>
    /// <remarks>An unexpected exception zeroes AInfo and becomes DDJPEG_ERR_MEMORY or
    /// DDJPEG_ERR_INTERNAL.</remarks>
    function Decode(ASource: Pointer; ASourceSize: Cardinal; ADest: Pointer;
      ADestSize: Cardinal; out AInfo: TJpegInfo): Integer; stdcall;
    /// <summary>
    /// Worst-case size of the stream Encode makes for this image; 0 if the dimensions or components are
    /// invalid.
    /// </summary>
    function EncodeBound(AWidth, AHeight, AComponents: Integer): Cardinal; stdcall;
    /// <summary>
    /// Encodes the pixels at the given quality into ADest; ADestSize is the capacity on input and the
    /// size on output.
    /// </summary>
    /// <returns>DDJPEG_ERR_INVALID_ARGUMENT for nil buffers or an invalid format; other failures map as
    /// in Decode.</returns>
    function Encode(APixels: Pointer; AWidth, AHeight, AComponents,
      AQuality: Integer; ADest: Pointer; var ADestSize: Cardinal): Integer; stdcall;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Jpeg.Decoder, DelphiDoom.Jpeg.Encoder;

{ TJpegEngine }

class function TJpegEngine.ResultOfException(AException: TObject): Integer;
begin
  if AException is EOutOfMemory then
    Result := DDJPEG_ERR_MEMORY
  else
    Result := DDJPEG_ERR_INTERNAL;
end;

function TJpegEngine.GetVersion: PAnsiChar;
begin
  Result := TJpegDecoder.Version;
end;

function TJpegEngine.GetInfo(ASource: Pointer; ASourceSize: Cardinal;
  out AInfo: TJpegInfo): Integer;
begin
  try
    Result := TJpegDecoder.ReadInfo(ASource, ASourceSize, AInfo);
  except
    on E: Exception do
    begin
      FillChar(AInfo, SizeOf(AInfo), 0);
      Result := ResultOfException(E);
    end;
  end;
end;

function TJpegEngine.Decode(ASource: Pointer; ASourceSize: Cardinal;
  ADest: Pointer; ADestSize: Cardinal; out AInfo: TJpegInfo): Integer;
begin
  try
    Result := TJpegDecoder.Decode(ASource, ASourceSize, ADest, ADestSize, AInfo);
  except
    on E: Exception do
    begin
      FillChar(AInfo, SizeOf(AInfo), 0);
      Result := ResultOfException(E);
    end;
  end;
end;

function TJpegEngine.EncodeBound(AWidth, AHeight, AComponents: Integer): Cardinal;
begin
  Result := TJpegEncoder.Bound(AWidth, AHeight, AComponents);
end;

function TJpegEngine.Encode(APixels: Pointer; AWidth, AHeight, AComponents,
  AQuality: Integer; ADest: Pointer; var ADestSize: Cardinal): Integer;
var
  LEncoder: TJpegEncoder;
begin
  if not Assigned(APixels) or not Assigned(ADest) or
     not TJpegEncoder.IsValidFormat(AWidth, AHeight, AComponents) then
    Exit(DDJPEG_ERR_INVALID_ARGUMENT);

  try
    LEncoder := TJpegEncoder.Create(APixels, AWidth, AHeight, AComponents, AQuality);
    try
      Result := LEncoder.Encode(ADest, ADestSize);
    finally
      LEncoder.Free;
    end;
  except
    on E: Exception do
      Result := ResultOfException(E);
  end;
end;

end.
