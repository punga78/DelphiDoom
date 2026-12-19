{******************************************************************************}
{                                                                              }
{  DelphiDoom: Xcom32 - shows a folder in the file explorer of Windows         }
{  (CrossPlatform::openExplorer) Derived from OpenXcom (the OpenXcom           }
{  Developers), available under the GNU General Public License, version 3 or   }
{  (at your option) any later version; see Games\Xcom\Formats\README.md for    }
{  the license of this unit                                                    }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Xcom.Win.FolderOpener;

{$I DelphiDoom.Xcom.inc}

interface

uses
  Winapi.Windows, Winapi.ShellAPI, System.SysUtils, DelphiDoom.XcomEngine.FolderOpener.Intf;

type
  /// <summary>IXcomFolderOpener on ShellExecute: the explorer opens the folder (a path that is not a folder is ignored)</summary>
  TXcomWinFolderOpener = class(TInterfacedObject, IXcomFolderOpener)
  public
    /// <summary>Opens the folder in the system file browser.</summary>
    procedure Open(const APath: string);
  end;

implementation

procedure TXcomWinFolderOpener.Open(const APath: string);
begin
  if (APath <> '') and DirectoryExists(APath) then
    ShellExecute(0, 'open', PChar(APath), nil, nil, SW_SHOWNORMAL);
end;

end.