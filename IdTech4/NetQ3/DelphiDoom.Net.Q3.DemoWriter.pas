{******************************************************************************}
{                                                                              }
{  DelphiDoom: net library - writer of the demo files of Quake III (.dm_68)    }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): cl_main.c       }
{  (CL_WriteDemoMessage, CL_StopRecord_f). Copyright (C) 1999-2005 id          }
{  Software, Inc.                                                              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Net.Q3.DemoWriter;
{$I DelphiDoom.Net.Q3.inc}

interface

uses
  System.SysUtils;

type
  /// <summary>
  ///   The container that <c>TQ3DemoReader</c> reads: for every message a 4 byte sequence number (little
  ///   endian), a 4 byte length and the bytes; the end is two times -1. Every record goes out in one call of the
  ///   procedure that is given, which appends it to the file
  /// </summary>
  TQ3DemoWriter = class
  strict private
    FWrite: TProc<TBytes>;
    FLength: Int64;
    procedure Put(ASequence, ALength: Integer; const AData: TBytes);
  public
    /// <summary>EArgumentNilException without the procedure that appends</summary>
    constructor Create(const AWrite: TProc<TBytes>);
    /// <summary>CL_WriteDemoMessage: the message as it came off the netchan, after its header</summary>
    procedure WriteMessage(ASequence: Integer; const AData: TBytes);
    /// <summary>The end marker of CL_StopRecord_f</summary>
    procedure WriteEnd;
    /// <summary>The bytes written so far (FS_FTell of the demo file)</summary>
    property Length: Int64 read FLength;
  end;

implementation

{ TQ3DemoWriter }

constructor TQ3DemoWriter.Create(const AWrite: TProc<TBytes>);
begin
  inherited Create;
  if not Assigned(AWrite) then
    raise EArgumentNilException.Create('AWrite');
  FWrite := AWrite;
end;

procedure TQ3DemoWriter.Put(ASequence, ALength: Integer; const AData: TBytes);
var
  LRecord: TBytes;
  LIndex: Integer;
begin
  SetLength(LRecord, 8 + System.Length(AData));
  for LIndex := 0 to 3 do
  begin
    LRecord[LIndex] := Byte(Cardinal(ASequence) shr (LIndex * 8));
    LRecord[4 + LIndex] := Byte(Cardinal(ALength) shr (LIndex * 8));
  end;
  if System.Length(AData) > 0 then
    Move(AData[0], LRecord[8], System.Length(AData));
  FWrite(LRecord);
  Inc(FLength, System.Length(LRecord));
end;

procedure TQ3DemoWriter.WriteMessage(ASequence: Integer; const AData: TBytes);
begin
  Put(ASequence, System.Length(AData), AData);
end;

procedure TQ3DemoWriter.WriteEnd;
begin
  Put(-1, -1, nil);
end;

end.
