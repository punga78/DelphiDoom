{******************************************************************************}
{                                                                              }
{  DelphiDoom: test shim of w_pak for the WAD tests (issue #283)               }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// Stands in for the real w_pak where the test compiles the real w_wad: the tests load no WAD from a PAK file.
unit w_pak;

{$I Doom32.inc}

interface

uses
  System.SysUtils,
  d_delphi;

const
  pm_full = 1;

type
  /// <summary>A file of the PAK file system: the tests have none</summary>
  TPakStream = class(TCachedFile)
  public
    /// <summary>Always fails</summary>
    constructor Create(const AFileName: string; const AMode: integer); reintroduce;
  end;

implementation

const
  SNoPak = 'The test shim of w_pak has no PAK file system: %s';

constructor TPakStream.Create(const AFileName: string; const AMode: integer);
begin
  raise ENotSupportedException.CreateFmt(SNoPak, [AFileName]);
end;

end.
