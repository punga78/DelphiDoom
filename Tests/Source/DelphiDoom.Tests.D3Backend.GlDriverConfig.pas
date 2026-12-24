{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the configuration of a context    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.GlDriverConfig;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DUnitX.TestFramework,
  DelphiDoom.D3Backend.GlDevice.Intf,
  DelphiDoom.D3Backend.GlDriverAnswers;

type
  [TestFixture]
  [Category('d3backend')]
  TTestD3BackendGlDriverConfig = class(TObject)
  strict private
    function Device(out AAnswers: TD3GlDriverAnswers): ID3GlDevice;
  public
    [Test]
    procedure DovrebbeLeggereLeEstensioniEILimitiDelDriver;
    [Test]
    procedure DovrebbeDareIlMinimoAUnDriverSenzaEstensioni;
    [Test]
    procedure DovrebbeNonChiedereLeUnitaDiImmagineSenzaProgrammiDiFrammento;
    [Test]
    procedure DovrebbeTenereIlConfrontoInFloatDellaVersione14;
  end;

implementation

uses
  dglOpenGL,
  DelphiDoom.D3Backend.RecordingGlDevice,
  DelphiDoom.D3Backend.Renderer.Types,
  DelphiDoom.D3Backend.GlDriverConfig,
  DelphiDoom.Tests.D3Backend.FakeRecorder;

{ TTestD3BackendGlDriverConfig }

function TTestD3BackendGlDriverConfig.Device(out AAnswers: TD3GlDriverAnswers): ID3GlDevice;
begin
  AAnswers := TD3GlDriverAnswers.Create;
  Result := TD3RecordingGlDevice.Create(TTestD3BackendRecorder.Create, AAnswers);
end;

procedure TTestD3BackendGlDriverConfig.DovrebbeLeggereLeEstensioniEILimitiDelDriver;
var
  LAnswers: TD3GlDriverAnswers;
  LDevice: ID3GlDevice;
  LConfig: TD3BackendRendererConfig;
begin
  LDevice := Device(LAnswers);
  LAnswers.QueueString(GL_EXTENSIONS, 'GL_ARB_multitexture GL_ARB_texture_cube_map GL_EXT_stencil_wrap ' +
    'GL_ARB_texture_compression GL_EXT_texture_compression_s3tc GL_EXT_texture_filter_anisotropic ' +
    'GL_EXT_depth_bounds_test GL_ARB_vertex_program GL_ARB_fragment_program GL_EXT_texture3D');
  LAnswers.QueueString(GL_VERSION, '2.1.0 Driver');
  LAnswers.QueueInteger(GL_MAX_TEXTURE_UNITS_ARB, 16);
  LAnswers.QueueInteger(GL_MAX_TEXTURE_IMAGE_UNITS_ARB, 32);
  LAnswers.QueueInteger(GL_STENCIL_BITS, 8);
  LAnswers.QueueInteger(GL_MAX_TEXTURE_SIZE, 4096);
  LConfig := TD3GlDriverConfig.Read(LDevice, 800, 600);
  Assert.AreEqual(800, LConfig.Gl.VidWidth);
  Assert.AreEqual(600, LConfig.Gl.VidHeight);
  Assert.AreEqual(8, LConfig.Gl.MaxTextureUnits, 'limited to MAX_MULTITEXTURE_UNITS');
  Assert.AreEqual(32, LConfig.Gl.MaxTextureImageUnits);
  Assert.AreEqual(8, LConfig.Gl.StencilBits);
  Assert.IsTrue(LConfig.Gl.CubeMapAvailable);
  Assert.IsTrue(LConfig.Gl.Texture3DAvailable);
  Assert.IsTrue(LConfig.Gl.StencilWrapAvailable);
  Assert.IsTrue(LConfig.Gl.DepthBoundsTestAvailable);
  Assert.AreEqual(4096, LConfig.Images.MaxTextureSize);
  Assert.IsTrue(LConfig.Images.TextureCompressionAvailable);
  Assert.IsTrue(LConfig.Images.AnisotropicAvailable);
  Assert.IsTrue(LConfig.Images.TextureLodBiasAvailable, 'OpenGL 2.1');
  Assert.IsFalse(LConfig.Images.SharedTexturePaletteAvailable);
  Assert.IsTrue(LConfig.Programs.VertexProgramAvailable);
  Assert.IsTrue(LConfig.Programs.FragmentProgramAvailable);
end;

procedure TTestD3BackendGlDriverConfig.DovrebbeDareIlMinimoAUnDriverSenzaEstensioni;
var
  LAnswers: TD3GlDriverAnswers;
  LDevice: ID3GlDevice;
  LConfig: TD3BackendRendererConfig;
begin
  // the GDI driver of Windows: OpenGL 1.1, no extension of the ARB2 path
  LDevice := Device(LAnswers);
  LAnswers.QueueString(GL_VERSION, '1.1.0');
  LAnswers.QueueInteger(GL_MAX_TEXTURE_SIZE, 1024);
  LConfig := TD3GlDriverConfig.Read(LDevice, 640, 480);
  Assert.AreEqual(1, LConfig.Gl.MaxTextureUnits);
  Assert.AreEqual(1, LConfig.Gl.MaxTextureImageUnits);
  Assert.IsFalse(LConfig.Gl.CubeMapAvailable);
  Assert.IsFalse(LConfig.Gl.StencilWrapAvailable);
  Assert.IsFalse(LConfig.Images.TextureCompressionAvailable);
  Assert.IsFalse(LConfig.Images.TextureLodBiasAvailable);
  Assert.IsFalse(LConfig.Programs.VertexProgramAvailable);
  Assert.IsFalse(LConfig.Programs.FragmentProgramAvailable);
end;

procedure TTestD3BackendGlDriverConfig.DovrebbeNonChiedereLeUnitaDiImmagineSenzaProgrammiDiFrammento;
var
  LAnswers: TD3GlDriverAnswers;
  LDevice: ID3GlDevice;
begin
  // GL_MAX_TEXTURE_IMAGE_UNITS_ARB is of GL_ARB_fragment_program: the queued answer must stay unread
  LDevice := Device(LAnswers);
  LAnswers.QueueString(GL_EXTENSIONS, 'GL_ARB_multitexture GL_ARB_vertex_program');
  LAnswers.QueueInteger(GL_MAX_TEXTURE_UNITS_ARB, 4);
  LAnswers.QueueInteger(GL_MAX_TEXTURE_IMAGE_UNITS_ARB, 32);
  Assert.AreEqual(4, TD3GlDriverConfig.Read(LDevice, 640, 480).Gl.MaxTextureImageUnits);
end;

procedure TTestD3BackendGlDriverConfig.DovrebbeTenereIlConfrontoInFloatDellaVersione14;
var
  LAnswers: TD3GlDriverAnswers;
  LDevice: ID3GlDevice;
begin
  // a defect kept: glConfig.glVersion is a float, 1.4f is below the double 1.4 of the comparison
  LDevice := Device(LAnswers);
  LAnswers.QueueString(GL_VERSION, '1.4.0');
  Assert.IsFalse(TD3GlDriverConfig.Read(LDevice, 640, 480).Images.TextureLodBiasAvailable, 'exactly 1.4');
  LDevice := Device(LAnswers);
  LAnswers.QueueString(GL_VERSION, '1.5');
  Assert.IsTrue(TD3GlDriverConfig.Read(LDevice, 640, 480).Images.TextureLodBiasAvailable, '1.5');
end;

end.
