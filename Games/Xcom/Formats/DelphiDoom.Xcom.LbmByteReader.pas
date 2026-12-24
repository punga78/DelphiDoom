{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom formats library - the cursor of the .LBM files             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{  (the library itself is derived from OpenXcom, GPL v3 or later: see          }
{  Games\Xcom\Formats\README.md)                                               }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Xcom.LbmByteReader;

{$I DelphiDoom.Xcom.inc}

interface

uses
  DelphiDoom.Bytes.Reader;

type
  /// <summary>
  ///   TByteReader on an IFF file: the numbers are big endian (ReadWordBE, ReadCardinalBE) and a read past the
  ///   end is EXcomDataException
  /// </summary>
  TXcomLbmByteReader = class(TByteReader)
  protected
    /// <summary>
    ///   The message gives the length of the data: a number that does not fit is missing its bytes from there on
    /// </summary>
    procedure RaiseOverrun(ACount: Integer); override;
  public
    /// <summary>The four characters of the id of a chunk</summary>
    function ReadId: AnsiString;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Xcom.Types;

procedure TXcomLbmByteReader.RaiseOverrun(ACount: Integer);
begin
  raise EXcomDataException.CreateFmt(SXcomLbmTooShort, [Size]);
end;

function TXcomLbmByteReader.ReadId: AnsiString;
var
  LIndex: Integer;
begin
  SetLength(Result, 4);
  for LIndex := 1 to 4 do
    Result[LIndex] := AnsiChar(ReadByte);
end;

end.
