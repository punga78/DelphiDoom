{******************************************************************************}
{                                                                              }
{  DelphiDoom: script host - importer of the classes of the scripts            }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{  It was the part of ps_import.pas that does not name the engine.             }
{                                                                              }
{******************************************************************************}

{$I PascalScriptCodegen.inc}

unit DelphiDoom.ScriptHost.ClassImporter;
{$I PascalScript.inc}

interface

uses
  ps_runtime,
  DelphiDoom.ScriptHost.Services.Intf;

type
  /// <summary>The importer of the classes at runtime: TObject and the classes of the catalog</summary>
  TPSDoomRuntimeClassImporter = class(TPSRuntimeClassImporter)
  private
    FServices: IScriptHostServices;
  public
    /// <summary>
    /// Creates the runtime importer, registers the stub TObject (its Free does nothing, the host owns
    /// the objects) and then every class of the catalog.
    /// </summary>
    /// <param name="AServices">
    ///   Services of the script host; its class catalog is registered into this importer.
    /// </param>
    constructor CreateDoomImporter(const AServices: IScriptHostServices); virtual;
    /// <summary>
    /// The services of the script host this importer was created with.
    /// </summary>
    property Services: IScriptHostServices read FServices;
  end;

implementation

type
  TRTLObject = class(TObject)
  public
    procedure FakeFree;
  end;

//==============================================================================
//
// TRTLObject.FakeFree
//
//==============================================================================
procedure TRTLObject.FakeFree;
begin
  // JVAL: Do nothing :)
  // Explanation:
  //   Since we can only use imported classes usage of Free procedure inside
  //   script could cause problems. Instead we use a stub method, and we leave
  //   the actual Free of the objects to the calling Application.
end;

//==============================================================================
//
// TPSDoomRuntimeClassImporter.CreateDoomImporter
//
//==============================================================================
constructor TPSDoomRuntimeClassImporter.CreateDoomImporter(const AServices: IScriptHostServices);
begin
  inherited Create;
  FServices := AServices;
  with Add2(TRTLObject, '!TOBJECT') do
  begin
    RegisterConstructor(@TRTLObject.Create, 'Create');
    RegisterMethod(@TRTLObject.FakeFree, 'Free');
  end;
  FServices.Classes.RegisterRuntime(Self);
end;

end.
