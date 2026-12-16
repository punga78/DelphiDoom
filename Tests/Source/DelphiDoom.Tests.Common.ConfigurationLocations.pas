{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the table of the options that depend on the renderer   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Common.ConfigurationLocations;

{$I Doom32.inc}

interface

uses
  DUnitX.TestFramework,
  DelphiDoom.Engine.Configuration.Locations.Types;

type
  [TestFixture]
  [Category('configuration')]
  TTestConfigurationLocations = class(TObject)
  strict private
    FSoftware: TEngineSoftwareOptionLocations;
    FOpenGl: TEngineGlOptionLocations;
    FShared: TEngineSharedOptionLocations;
    FSoftwareStorage: array[0..63] of NativeInt;
    FOpenGlStorage: array[0..63] of NativeInt;
    FSharedStorage: array[0..63] of NativeInt;
    function GroupOf(ALocation: Pointer): Char;
  public
    [Setup]
    procedure Setup;
    [Test]
    procedure DovrebbeDareLeCinquantaDueRigheDellaVecchiaTabellaNelloStessoOrdine;
    [Test]
    procedure DovrebbePrendereOgniRigaDalRendererDellaVecchiaTabella;
    [Test]
    procedure DovrebbeUsareOgniVariabileDeiRendererUnaVoltaSalvoWhiteFogDensity;
    [Test]
    procedure DovrebbeSollevareEccezioneSeUnaVariabileENil;
    [Test]
    procedure DovrebbeDareUnaCopiaDelleRighe;
    [Test]
    procedure DovrebbeDareIlTipoDelleRigheDiMDefs;
  end;

implementation

uses
  System.SysUtils,
  System.Generics.Collections,
  DelphiDoom.Engine.Configuration.Defs.Types,
  DelphiDoom.Engine.Configuration.Locations.Intf,
  DelphiDoom.Engine.Configuration.Locations;

type
  TPointerFields = array[0..63] of Pointer;
  PPointerFields = ^TPointerFields;

  TExpectedRow = record
    Name: string;
    // S: variable of the software renderer, G: of the OpenGL renderer, C: of the renderer of the program
    Group: Char;
  end;

const
  // the rows of the two tables before issue #252 (slice 2), in their order: S if the software table pointed to a
  // variable of the software renderer and the OpenGL table to a reserve, G the other way round, C if both
  // pointed to a variable of their renderer; soft_fullscreen and gl_fullscreen are the variables of doomdef
  EXPECTED_ROWS: array[0..51] of TExpectedRow = (
    (Name: 'soft_screenwidth'; Group: 'S'), (Name: 'soft_screenheight'; Group: 'S'),
    (Name: 'soft_fullscreen'; Group: 'S'), (Name: 'soft_windowxpos'; Group: 'S'),
    (Name: 'soft_windowypos'; Group: 'S'), (Name: 'gl_screenwidth'; Group: 'G'),
    (Name: 'gl_screenheight'; Group: 'G'), (Name: 'gl_fullscreen'; Group: 'G'),
    (Name: 'gl_windowxpos'; Group: 'G'), (Name: 'gl_windowypos'; Group: 'G'),
    (Name: 'fixstallhack'; Group: 'S'), (Name: 'usefake3d'; Group: 'S'),
    (Name: 'optimizedthingsrendering'; Group: 'S'), (Name: 'precisescalefromglobalangle'; Group: 'S'),
    (Name: 'r_uselightmaps'; Group: 'S'), (Name: 'r_lightmaponmasked'; Group: 'S'),
    (Name: 'r_lightmapfadeoutfunc'; Group: 'S'), (Name: 'r_lightmaponemitters'; Group: 'S'),
    (Name: 'lightmapcolorintensity'; Group: 'S'), (Name: 'lightwidthfactor'; Group: 'S'),
    (Name: 'r_blitmultiplier'; Group: 'S'), (Name: 'preciseslopedrawing'; Group: 'S'),
    (Name: 'r_fakecontrast'; Group: 'C'), (Name: 'default_transparent_filter_percent'; Group: 'G'),
    (Name: 'use_fog'; Group: 'G'), (Name: 'fog_density'; Group: 'G'),
    (Name: 'use_white_fog'; Group: 'G'), (Name: 'white_fog_density'; Group: 'G'),
    (Name: 'gl_nearclip'; Group: 'G'), (Name: 'gl_tex_filter'; Group: 'G'),
    (Name: 'gl_texture_filter_anisotropic'; Group: 'G'), (Name: 'gl_renderwireframe'; Group: 'G'),
    (Name: 'gl_no_glfinish_hack'; Group: 'G'), (Name: 'gl_old_ripple_effect'; Group: 'G'),
    (Name: 'gl_drawsky'; Group: 'G'), (Name: 'gl_stencilsky'; Group: 'G'),
    (Name: 'gl_drawmodels'; Group: 'G'), (Name: 'gl_smoothmodelmovement'; Group: 'G'),
    (Name: 'gl_precachemodeltextures'; Group: 'G'), (Name: 'gl_uselightmaps'; Group: 'G'),
    (Name: 'gl_drawshadows'; Group: 'G'), (Name: 'gl_screensync'; Group: 'G'),
    (Name: 'gl_linear_hud'; Group: 'G'), (Name: 'gl_add_all_lines'; Group: 'G'),
    (Name: 'gl_drawvoxels'; Group: 'G'), (Name: 'r_drawvoxels'; Group: 'S'),
    (Name: 'r_voxellightmapaccuracy'; Group: 'S'), (Name: 'vx_maxoptimizerpasscount'; Group: 'G'),
    (Name: 'r_generatespritesfromvoxels'; Group: 'C'), (Name: 'showfullhdlogo'; Group: 'S'),
    (Name: 'force_numwallrenderingthreads_8bit'; Group: 'S'),
    (Name: 'force_numwallrenderingthreads_32bit'; Group: 'S'));

  // the kind of each row in m_defs (_type), in the order of EXPECTED_ROWS: I tInteger, B tBoolean, S tString
  EXPECTED_KINDS = 'IIIIIIIBIIBBBBBBIBIIIBBIBIBIISBBBBBBBBBBBBBBBBIIBBII';

// every pointer field of the record gets the address of its own cell of the storage
procedure FillFields(var ARecord; ARecordSize: Integer; var AStorage: array of NativeInt);
var
  LFields: PPointerFields;
  LIndex: Integer;
begin
  LFields := @ARecord;
  for LIndex := 0 to ARecordSize div SizeOf(Pointer) - 1 do
    LFields[LIndex] := @AStorage[LIndex];
end;

{ TTestConfigurationLocations }

procedure TTestConfigurationLocations.Setup;
begin
  FillFields(FSoftware, SizeOf(FSoftware), FSoftwareStorage);
  FillFields(FOpenGl, SizeOf(FOpenGl), FOpenGlStorage);
  FillFields(FShared, SizeOf(FShared), FSharedStorage);
end;

function TTestConfigurationLocations.GroupOf(ALocation: Pointer): Char;
begin
  if (NativeUInt(ALocation) >= NativeUInt(@FSoftwareStorage[0])) and
    (NativeUInt(ALocation) <= NativeUInt(@FSoftwareStorage[High(FSoftwareStorage)])) then
    Result := 'S'
  else if (NativeUInt(ALocation) >= NativeUInt(@FOpenGlStorage[0])) and
    (NativeUInt(ALocation) <= NativeUInt(@FOpenGlStorage[High(FOpenGlStorage)])) then
    Result := 'G'
  else if (NativeUInt(ALocation) >= NativeUInt(@FSharedStorage[0])) and
    (NativeUInt(ALocation) <= NativeUInt(@FSharedStorage[High(FSharedStorage)])) then
    Result := 'C'
  else
    Result := '?';
end;

procedure TTestConfigurationLocations.DovrebbeDareLeCinquantaDueRigheDellaVecchiaTabellaNelloStessoOrdine;
var
  LLocations: IEngineConfigurationLocations;
  LRows: TArray<TEngineConfigurationLocation>;
  LIndex: Integer;
begin
  LLocations := TEngineConfigurationLocations.Create(FSoftware, FOpenGl, FShared);
  LRows := LLocations.Locations;
  Assert.AreEqual(Integer(Length(EXPECTED_ROWS)), Integer(Length(LRows)));
  for LIndex := 0 to High(LRows) do
    Assert.AreEqual(EXPECTED_ROWS[LIndex].Name, LRows[LIndex].Name);
end;

procedure TTestConfigurationLocations.DovrebbePrendereOgniRigaDalRendererDellaVecchiaTabella;
var
  LLocations: IEngineConfigurationLocations;
  LRows: TArray<TEngineConfigurationLocation>;
  LIndex: Integer;
begin
  LLocations := TEngineConfigurationLocations.Create(FSoftware, FOpenGl, FShared);
  LRows := LLocations.Locations;
  for LIndex := 0 to High(LRows) do
    Assert.AreEqual(EXPECTED_ROWS[LIndex].Group, GroupOf(LRows[LIndex].Location), LRows[LIndex].Name);
end;

procedure TTestConfigurationLocations.DovrebbeUsareOgniVariabileDeiRendererUnaVoltaSalvoWhiteFogDensity;
var
  LLocations: IEngineConfigurationLocations;
  LRow: TEngineConfigurationLocation;
  LTaken: TDictionary<Pointer, string>;
  LTakenBy: string;
begin
  LLocations := TEngineConfigurationLocations.Create(FSoftware, FOpenGl, FShared);
  LTaken := TDictionary<Pointer, string>.Create;
  try
    for LRow in LLocations.Locations do
    begin
      if LTaken.TryGetValue(LRow.Location, LTakenBy) then
      begin
        // the defect of the old table: white_fog_density reads and writes fog_density
        Assert.AreEqual('fog_density', LTakenBy, LRow.Name);
        Assert.AreEqual('white_fog_density', LRow.Name);
      end
      else
        LTaken.Add(LRow.Location, LRow.Name);
    end;
    // every field of the three records has a row
    Assert.AreEqual(Integer((SizeOf(FSoftware) + SizeOf(FOpenGl) + SizeOf(FShared)) div SizeOf(Pointer)),
      Integer(LTaken.Count));
  finally
    LTaken.Free;
  end;
end;

procedure TTestConfigurationLocations.DovrebbeSollevareEccezioneSeUnaVariabileENil;
var
  LSoftware: TEngineSoftwareOptionLocations;
  LOpenGl: TEngineGlOptionLocations;
  LShared: TEngineSharedOptionLocations;
  LCreate: TTestLocalMethod;
begin
  LSoftware := FSoftware;
  LOpenGl := FOpenGl;
  LOpenGl.TextureFilter := nil;
  LShared := FShared;
  LCreate :=
    procedure
    begin
      TEngineConfigurationLocations.Create(LSoftware, LOpenGl, LShared).Free;
    end;
  Assert.WillRaise(LCreate, EEngineConfigurationException);
end;

procedure TTestConfigurationLocations.DovrebbeDareUnaCopiaDelleRighe;
var
  LLocations: IEngineConfigurationLocations;
  LRows: TArray<TEngineConfigurationLocation>;
begin
  LLocations := TEngineConfigurationLocations.Create(FSoftware, FOpenGl, FShared);
  LRows := LLocations.Locations;
  LRows[0].Name := 'changed';
  Assert.AreEqual('soft_screenwidth', LLocations.Locations[0].Name);
end;

procedure TTestConfigurationLocations.DovrebbeDareIlTipoDelleRigheDiMDefs;
const
  KIND_LETTERS: array[ttype_t] of Char = ('S', 'I', 'B', 'G');
var
  LLocations: IEngineConfigurationLocations;
  LRows: TArray<TEngineConfigurationLocation>;
  LIndex: Integer;
begin
  // the type of the field of the renderer gives the kind (issue #273): TEngineConfigurationRows refuses a row of
  // m_defs whose kind is not that of its variable
  LLocations := TEngineConfigurationLocations.Create(FSoftware, FOpenGl, FShared);
  LRows := LLocations.Locations;
  Assert.AreEqual(Length(EXPECTED_KINDS), Integer(Length(LRows)));
  for LIndex := 0 to High(LRows) do
    Assert.AreEqual(EXPECTED_KINDS[LIndex + 1], KIND_LETTERS[LRows[LIndex].Kind], LRows[LIndex].Name);
end;

end.
