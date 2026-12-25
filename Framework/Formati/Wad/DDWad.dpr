{******************************************************************************}
{                                                                              }
{  DDWad.dll: WAD, PAK, ZIP and folder reader and WAD writer for DelphiDoom    }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
library DDWad;

// the 64-bit library is DD<Name>64.dll, so that it never overwrites or gets confused with the 32-bit one
{$IFDEF CPUX64}
{$LIBSUFFIX '64'}
{$ENDIF}

uses
  DelphiDoom.Wad.Types in 'DelphiDoom.Wad.Types.pas',
  DelphiDoom.Wad.Name in 'DelphiDoom.Wad.Name.pas',
  DelphiDoom.Wad.Intf in 'DelphiDoom.Wad.Intf.pas',
  DelphiDoom.Wad.Indicators in 'DelphiDoom.Wad.Indicators.pas',
  DelphiDoom.Wad.Source.Base in 'Source\DelphiDoom.Wad.Source.Base.pas',
  DelphiDoom.Wad.Source.Wad in 'Source\DelphiDoom.Wad.Source.Wad.pas',
  DelphiDoom.Wad.Source.Wad2 in 'Source\DelphiDoom.Wad.Source.Wad2.pas',
  DelphiDoom.Wad.Source.Pak in 'Source\DelphiDoom.Wad.Source.Pak.pas',
  DelphiDoom.Wad.Zip.Intf in 'DelphiDoom.Wad.Zip.Intf.pas',
  DelphiDoom.Wad.Source.Zip in 'Source\DelphiDoom.Wad.Source.Zip.pas',
  DelphiDoom.Wad.Source.Folder in 'Source\DelphiDoom.Wad.Source.Folder.pas',
  DelphiDoom.Wad.Source.SingleFile in 'Source\DelphiDoom.Wad.Source.SingleFile.pas',
  DelphiDoom.Wad.Directory in 'DelphiDoom.Wad.Directory.pas',
  DelphiDoom.Wad.Builder in 'DelphiDoom.Wad.Builder.pas',
  DelphiDoom.Wad.LumpCache in 'DelphiDoom.Wad.LumpCache.pas',
  DelphiDoom.Wad.Pak.Types in 'Pak\DelphiDoom.Wad.Pak.Types.pas',
  DelphiDoom.Wad.Pak.Intf in 'Pak\DelphiDoom.Wad.Pak.Intf.pas',
  DelphiDoom.Wad.PakPathResolver.Intf in 'DelphiDoom.Wad.PakPathResolver.Intf.pas',
  DelphiDoom.Wad.Pak.Names in 'Pak\DelphiDoom.Wad.Pak.Names.pas',
  DelphiDoom.Wad.Pak.Index in 'Pak\DelphiDoom.Wad.Pak.Index.pas',
  DelphiDoom.Wad.Pak.PathResolver in 'Pak\DelphiDoom.Wad.Pak.PathResolver.pas',
  DelphiDoom.Wad.Factory in 'DelphiDoom.Wad.Factory.pas',
  DelphiDoom.Wad.Dll.Intf in 'Dll\DelphiDoom.Wad.Dll.Intf.pas',
  DelphiDoom.Wad.Dll.Text in 'Dll\DelphiDoom.Wad.Dll.Text.pas',
  DelphiDoom.Wad.Dll.ErrorSink in 'Dll\DelphiDoom.Wad.Dll.ErrorSink.pas',
  DelphiDoom.Wad.Dll.SourceAdapter in 'Dll\DelphiDoom.Wad.Dll.SourceAdapter.pas',
  DelphiDoom.Wad.Dll.DirectoryAdapter in 'Dll\DelphiDoom.Wad.Dll.DirectoryAdapter.pas',
  DelphiDoom.Wad.Dll.BuilderAdapter in 'Dll\DelphiDoom.Wad.Dll.BuilderAdapter.pas',
  DelphiDoom.Wad.Dll.Engine in 'Dll\DelphiDoom.Wad.Dll.Engine.pas';

function DDWadCreate(out AWad: IWadDll): Integer; stdcall;
begin
  AWad := nil;
  try
    AWad := TWadDllEngine.Create;
    Result := WADDLL_OK;
  except
    Result := WADDLL_ERR_OUT_OF_MEMORY;
  end;
end;

exports
  DDWadCreate;

begin
end.