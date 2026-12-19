{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - where the temporary files go                           }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Platform.TempDirectory;

interface

uses
  DelphiDoom.CommandLine.Intf,
  DelphiDoom.CommandLine.SaveFileNames.Intf,
  DelphiDoom.Platform.Intf;

type
  /// <summary>
  ///   ITempDirectory of the engine: DATA\TMP\ next to the save files (with the working
  ///   directory of the CD-ROM when the game runs from one)
  /// </summary>
  TEngineTempDirectory = class(TInterfacedObject, ITempDirectory)
  strict private
    FSaveFileNames: ISaveFileNames;
  public
    /// <summary>
    ///   ASaveFileNames resolves file names relative to the folder of the saved files (and the CD-ROM working folder
    ///   when used); it is kept. Raises EArgumentNilException if it is nil.
    /// </summary>
    /// <param name="ASaveFileNames">Puts DATA\ in the working folder of the CD-ROM when needed</param>
    constructor Create(const ASaveFileNames: ISaveFileNames);
    /// <summary>
    ///   Returns the temporary folder as DATA\TMP\ resolved by ISaveFileNames, so it lives next to the save files,
    ///   with a trailing backslash.
    /// </summary>
    function Directory: string;
  end;

implementation

uses
  System.SysUtils;

const
  SSaveFileNamesIsNil = 'TEngineTempDirectory: the names of the saved files are nil';

{ TEngineTempDirectory }

constructor TEngineTempDirectory.Create(const ASaveFileNames: ISaveFileNames);
begin
  inherited Create;
  if not Assigned(ASaveFileNames) then
    raise EArgumentNilException.Create(SSaveFileNamesIsNil);
  FSaveFileNames := ASaveFileNames;
end;

function TEngineTempDirectory.Directory: string;
begin
  Result := FSaveFileNames.ResolveName('DATA\') + 'TMP\';
end;

end.
