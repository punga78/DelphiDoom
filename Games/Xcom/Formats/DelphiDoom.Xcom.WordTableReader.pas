{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom formats library - LOFTEMPS.DAT, a row of 16 bit numbers    }
{  Derived from OpenXcom (the OpenXcom Developers), available under the GNU    }
{  General Public License, version 3 or (at your option) any later version;    }
{  see Games\Xcom\Formats\README.md for the license of this unit               }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Xcom.WordTableReader;

{$I DelphiDoom.Xcom.inc}

interface

uses
  System.SysUtils, DelphiDoom.Xcom.Intf;

type
  /// <summary>MapDataSet::loadLOFTEMPS: 16 bit little endian words, one after the other</summary>
  TXcomWordTableReader = class(TInterfacedObject, IXcomWordTableReader)
  public
    /// <summary>The words of ABytes in their order; a last odd byte is left out</summary>
    function Read(const ABytes: TBytes): TArray<Word>;
  end;

implementation

uses
  DelphiDoom.Bytes.Reader;

{ TXcomWordTableReader }

function TXcomWordTableReader.Read(const ABytes: TBytes): TArray<Word>;
var
  LIndex: Integer;
  LReader: TByteReader;
begin
  // a last odd byte is not a word and is left out
  SetLength(Result, Length(ABytes) div 2);
  LReader := TByteReader.Create(ABytes);
  try
    for LIndex := 0 to High(Result) do
      Result[LIndex] := LReader.ReadWord;
  finally
    LReader.Free;
  end;
end;

end.
