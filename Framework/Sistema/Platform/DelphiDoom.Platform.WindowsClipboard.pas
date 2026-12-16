{******************************************************************************}
{                                                                              }
{  DelphiDoom: platform library - the clipboard of Windows                     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Platform.WindowsClipboard;
{$I DelphiDoom.Platform.inc}

interface

uses
  DelphiDoom.Platform.Clipboard.Intf;

type
  /// <summary>IClipboardText on OpenClipboard and CF_TEXT: Windows converts the Unicode text to the ANSI code page
  /// </summary>
  TWindowsClipboardText = class(TInterfacedObject, IClipboardText)
  public
    /// <summary>The characters of a block of ASize bytes: up to the first NUL, at most ASize - 1</summary>
    class function TextOf(AData: PAnsiChar; ASize: NativeUInt): AnsiString; static;
    /// <inheritdoc/>
    function TryGetText(out AText: AnsiString): Boolean;
  end;

implementation

uses
  Winapi.Windows;

{ TWindowsClipboardText }

class function TWindowsClipboardText.TextOf(AData: PAnsiChar; ASize: NativeUInt): AnsiString;
var
  LLength: NativeUInt;
begin
  LLength := 0;
  if Assigned(AData) then
    while (LLength + 1 < ASize) and (AData[LLength] <> #0) do
      Inc(LLength);
  SetString(Result, AData, LLength);
end;

function TWindowsClipboardText.TryGetText(out AText: AnsiString): Boolean;
var
  LHandle: THandle;
  LData: PAnsiChar;
begin
  AText := '';
  Result := False;
  if not OpenClipboard(0) then
    Exit;
  try
    LHandle := GetClipboardData(CF_TEXT);
    if LHandle = 0 then
      Exit;
    LData := GlobalLock(LHandle);
    if not Assigned(LData) then
      Exit;
    try
      AText := TextOf(LData, GlobalSize(LHandle));
      Result := True;
    finally
      GlobalUnlock(LHandle);
    end;
  finally
    CloseClipboard;
  end;
end;

end.
