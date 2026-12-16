{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III host library - the "cp" command of a pure client      }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): cl_main.c       }
{  (CL_SendPureChecksums, CL_ResetPureClientAtServer). Copyright (C)           }
{  1999-2005 Id Software, Inc. This unit is derived from the Quake III Arena   }
{  source code and is therefore available under the GNU General Public         }
{  License, version 2 or (at your option) any later version.                   }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Host.PureClientCommand;
{$I DelphiDoom.Q3Host.inc}

interface

uses
  System.SysUtils, DelphiDoom.Q3Host.Pak.Intf;

type
  /// <summary>The reliable commands with which a client tells a server what it has loaded</summary>
  TQ3PureClientCommand = class
  public
    /// <summary>The text of "vdr": the client is not pure until new checksums are sent (CL_ResetPureClientAtServer)</summary>
    const ResetText = 'vdr';
    /// <summary>
    ///   CL_SendPureChecksums: "cp serverId checksums", with the checksums of the paks the client referenced; the C
    ///   writes "Yf" and adds 10 to the two letters, and the text is cut to MAX_INFO_VALUE - 1 characters
    /// </summary>
    class function Checksums(const APaks: IQ3PakChecksums; AServerId: Integer): AnsiString; static;
  end;

implementation

class function TQ3PureClientCommand.Checksums(const APaks: IQ3PakChecksums; AServerId: Integer): AnsiString;
const
  MAX_INFO_VALUE = 1024;
var
  LIndex: Integer;
begin
  Result := Copy(AnsiString('Yf ' + IntToStr(AServerId) + ' ') + APaks.ReferencedPureChecksums, 1, MAX_INFO_VALUE - 1);
  for LIndex := 1 to 2 do
    Result[LIndex] := AnsiChar(Ord(Result[LIndex]) + 10);
end;

end.
