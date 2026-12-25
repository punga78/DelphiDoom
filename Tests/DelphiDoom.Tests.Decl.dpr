{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the declaration manager (DUnitX)                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
program DelphiDoom.Tests.Decl;

{$APPTYPE CONSOLE}
{$STRONGLINKTYPES ON}

uses
  DelphiDoom.Tests.Shared.GuardedMemory in 'Source\DelphiDoom.Tests.Shared.GuardedMemory.pas',
  System.SysUtils,
  DUnitX.Loggers.Console,
  DUnitX.Loggers.Xml.NUnit,
  DUnitX.TestFramework,
  DelphiDoom.Scanner.IdCNumbers in '..\Framework\Base\Scanner\DelphiDoom.Scanner.IdCNumbers.pas',
  DelphiDoom.Scanner.IdParser.Types in '..\Framework\Base\Scanner\IdParser\DelphiDoom.Scanner.IdParser.Types.pas',
  DelphiDoom.Scanner.IdParser.Intf in '..\Framework\Base\Scanner\IdParser\DelphiDoom.Scanner.IdParser.Intf.pas',
  DelphiDoom.Scanner.IdDict in '..\Framework\Base\Scanner\DelphiDoom.Scanner.IdDict.pas',
  DelphiDoom.Wad.Types in '..\Framework\Formati\Wad\DelphiDoom.Wad.Types.pas',
  DelphiDoom.Wad.Name in '..\Framework\Formati\Wad\DelphiDoom.Wad.Name.pas',
  DelphiDoom.Wad.Text in '..\Framework\Formati\Wad\DelphiDoom.Wad.Text.pas',
  DelphiDoom.Wad.FileBase in '..\Framework\Formati\Wad\DelphiDoom.Wad.FileBase.pas',
  DelphiDoom.Wad.Intf in '..\Framework\Formati\Wad\DelphiDoom.Wad.Intf.pas',
  DelphiDoom.Wad.Indicators in '..\Framework\Formati\Wad\DelphiDoom.Wad.Indicators.pas',
  DelphiDoom.Wad.Source.Base in '..\Framework\Formati\Wad\Source\DelphiDoom.Wad.Source.Base.pas',
  DelphiDoom.Wad.Zip.Intf in '..\Framework\Formati\Wad\DelphiDoom.Wad.Zip.Intf.pas',
  DelphiDoom.Wad.Source.Zip in '..\Framework\Formati\Wad\Source\DelphiDoom.Wad.Source.Zip.pas',
  DelphiDoom.Wad.Fs.Types in '..\Framework\Formati\Wad\Fs\DelphiDoom.Wad.Fs.Types.pas',
  DelphiDoom.Wad.Fs.Intf in '..\Framework\Formati\Wad\Fs\DelphiDoom.Wad.Fs.Intf.pas',
  DelphiDoom.Wad.Fs.Search.Intf in '..\Framework\Formati\Wad\Fs\DelphiDoom.Wad.Fs.Search.Intf.pas',
  DelphiDoom.Wad.Fs.GameFolder.Intf in '..\Framework\Formati\Wad\Fs\DelphiDoom.Wad.Fs.GameFolder.Intf.pas',
  DelphiDoom.Wad.GameSearchFilter.Intf in '..\Framework\Formati\Wad\DelphiDoom.Wad.GameSearchFilter.Intf.pas',
  DelphiDoom.Wad.Fs.Write.Intf in '..\Framework\Formati\Wad\Fs\DelphiDoom.Wad.Fs.Write.Intf.pas',
  DelphiDoom.Wad.Fs.Paths in '..\Framework\Formati\Wad\Fs\DelphiDoom.Wad.Fs.Paths.pas',
  DelphiDoom.Wad.Fs.AddonParser in '..\Framework\Formati\Wad\Fs\DelphiDoom.Wad.Fs.AddonParser.pas',
  DelphiDoom.Wad.Fs.Disk in '..\Framework\Formati\Wad\Fs\DelphiDoom.Wad.Fs.Disk.pas',
  DelphiDoom.Wad.Fs.Pack in '..\Framework\Formati\Wad\Fs\DelphiDoom.Wad.Fs.Pack.pas',
  DelphiDoom.Wad.Fs.PackLoader in '..\Framework\Formati\Wad\Fs\DelphiDoom.Wad.Fs.PackLoader.pas',
  DelphiDoom.Wad.Fs.GameFile in '..\Framework\Formati\Wad\Fs\DelphiDoom.Wad.Fs.GameFile.pas',
  DelphiDoom.Wad.Fs.FileSystem in '..\Framework\Formati\Wad\Fs\DelphiDoom.Wad.Fs.FileSystem.pas',
  DelphiDoom.Wad.Fs.DiskWriter in '..\Framework\Formati\Wad\Fs\DelphiDoom.Wad.Fs.DiskWriter.pas',
  DelphiDoom.Wad.Fs.WriteFile in '..\Framework\Formati\Wad\Fs\DelphiDoom.Wad.Fs.WriteFile.pas',
  DelphiDoom.Wad.Fs.Writer in '..\Framework\Formati\Wad\Fs\DelphiDoom.Wad.Fs.Writer.pas',
  DelphiDoom.Wad.Fs.ModList.Intf in '..\Framework\Formati\Wad\Fs\DelphiDoom.Wad.Fs.ModList.Intf.pas',
  DelphiDoom.Wad.Fs.PureServer.Intf in '..\Framework\Formati\Wad\Fs\DelphiDoom.Wad.Fs.PureServer.Intf.pas',
  DelphiDoom.Wad.Fs.ModLister in '..\Framework\Formati\Wad\Fs\DelphiDoom.Wad.Fs.ModLister.pas',
  DelphiDoom.Wad.Fs.PackStatus in '..\Framework\Formati\Wad\Fs\DelphiDoom.Wad.Fs.PackStatus.pas',
  DelphiDoom.Wad.Fs.PureRestartOrder in '..\Framework\Formati\Wad\Fs\DelphiDoom.Wad.Fs.PureRestartOrder.pas',
  DelphiDoom.Wad.Fs.SearchArrangement.Intf in '..\Framework\Formati\Wad\Fs\DelphiDoom.Wad.Fs.SearchArrangement.Intf.pas',
  DelphiDoom.Wad.Fs.PureServer in '..\Framework\Formati\Wad\Fs\DelphiDoom.Wad.Fs.PureServer.pas',
  DelphiDoom.Wad.Fs.Factory in '..\Framework\Formati\Wad\Fs\DelphiDoom.Wad.Fs.Factory.pas',
  DelphiDoom.Console.CmdSystem.Types in '..\Framework\Base\Console\CmdSystem\DelphiDoom.Console.CmdSystem.Types.pas',
  DelphiDoom.Console.CmdSystem.Intf in '..\Framework\Base\Console\CmdSystem\DelphiDoom.Console.CmdSystem.Intf.pas',
  DelphiDoom.Console.CmdSystem.CommandList in '..\Framework\Base\Console\CmdSystem\DelphiDoom.Console.CmdSystem.CommandList.pas',
  DelphiDoom.Console.CmdSystem.Buffer in '..\Framework\Base\Console\CmdSystem\DelphiDoom.Console.CmdSystem.Buffer.pas',
  DelphiDoom.Console.CmdSystem.System in '..\Framework\Base\Console\CmdSystem\DelphiDoom.Console.CmdSystem.System.pas',
  DelphiDoom.Console.CmdSystem.Completions in '..\Framework\Base\Console\CmdSystem\DelphiDoom.Console.CmdSystem.Completions.pas',
  DelphiDoom.Console.Text in '..\Framework\Base\Console\DelphiDoom.Console.Text.pas',
  DelphiDoom.Console.Types in '..\Framework\Base\Console\DelphiDoom.Console.Types.pas',
  DelphiDoom.Console.Intf in '..\Framework\Base\Console\DelphiDoom.Console.Intf.pas',
  DelphiDoom.Console.Numbers in '..\Framework\Base\Console\DelphiDoom.Console.Numbers.pas',
  DelphiDoom.Console.MaskMatcher in '..\Framework\Base\Console\DelphiDoom.Console.MaskMatcher.pas',
  DelphiDoom.Console.CVar.Types in '..\Framework\Base\Console\CVar\DelphiDoom.Console.CVar.Types.pas',
  DelphiDoom.Console.CVar.Context in '..\Framework\Base\Console\CVar\DelphiDoom.Console.CVar.Context.pas',
  DelphiDoom.Console.CVar.Variable in '..\Framework\Base\Console\CVar\DelphiDoom.Console.CVar.Variable.pas',
  DelphiDoom.Console.CVar.Intf in '..\Framework\Base\Console\CVar\DelphiDoom.Console.CVar.Intf.pas',
  DelphiDoom.Console.CVar.System in '..\Framework\Base\Console\CVar\DelphiDoom.Console.CVar.System.pas',
  DelphiDoom.Decl.Types in '..\IdTech4\Decl\DelphiDoom.Decl.Types.pas',
  DelphiDoom.Decl.Source.Intf in '..\IdTech4\Decl\DelphiDoom.Decl.Source.Intf.pas',
  DelphiDoom.Decl.Statistics.Intf in '..\IdTech4\Decl\DelphiDoom.Decl.Statistics.Intf.pas',
  DelphiDoom.Decl.Source.Memory in '..\IdTech4\Decl\DelphiDoom.Decl.Source.Memory.pas',
  DelphiDoom.Decl.Intf in '..\IdTech4\Decl\DelphiDoom.Decl.Intf.pas',
  DelphiDoom.Decl.Base in '..\IdTech4\Decl\DelphiDoom.Decl.Base.pas',
  DelphiDoom.Decl.TypeInfo in '..\IdTech4\Decl\DelphiDoom.Decl.TypeInfo.pas',
  DelphiDoom.Decl.Entry in '..\IdTech4\Decl\DelphiDoom.Decl.Entry.pas',
  DelphiDoom.Decl.Manager in '..\IdTech4\Decl\DelphiDoom.Decl.Manager.pas',
  DelphiDoom.Decl.Table in '..\IdTech4\Decl\DelphiDoom.Decl.Table.pas',
  DelphiDoom.Decl.Skin in '..\IdTech4\Decl\DelphiDoom.Decl.Skin.pas',
  DelphiDoom.Decl.EntityDef in '..\IdTech4\Decl\DelphiDoom.Decl.EntityDef.pas',
  DelphiDoom.Decl.Pda in '..\IdTech4\Decl\DelphiDoom.Decl.Pda.pas',
  DelphiDoom.Decl.Email in '..\IdTech4\Decl\DelphiDoom.Decl.Email.pas',
  DelphiDoom.Decl.Video in '..\IdTech4\Decl\DelphiDoom.Decl.Video.pas',
  DelphiDoom.Decl.Audio in '..\IdTech4\Decl\DelphiDoom.Decl.Audio.pas',
  DelphiDoom.Decl.Material.Types in '..\IdTech4\Decl\DelphiDoom.Decl.Material.Types.pas',
  DelphiDoom.Decl.Material.Intf in '..\IdTech4\Decl\DelphiDoom.Decl.Material.Intf.pas',
  DelphiDoom.Decl.Material.Registers in '..\IdTech4\Decl\DelphiDoom.Decl.Material.Registers.pas',
  DelphiDoom.Decl.Material.ExpressionParser in '..\IdTech4\Decl\DelphiDoom.Decl.Material.ExpressionParser.pas',
  DelphiDoom.Decl.Material.Evaluator in '..\IdTech4\Decl\DelphiDoom.Decl.Material.Evaluator.pas',
  DelphiDoom.Decl.Material.SurfaceParms in '..\IdTech4\Decl\DelphiDoom.Decl.Material.SurfaceParms.pas',
  DelphiDoom.Decl.Material.BlendModes in '..\IdTech4\Decl\DelphiDoom.Decl.Material.BlendModes.pas',
  DelphiDoom.Decl.Material.StageParser in '..\IdTech4\Decl\DelphiDoom.Decl.Material.StageParser.pas',
  DelphiDoom.Decl.Material.Data in '..\IdTech4\Decl\DelphiDoom.Decl.Material.Data.pas',
  DelphiDoom.Decl.Material.Parser in '..\IdTech4\Decl\DelphiDoom.Decl.Material.Parser.pas',
  DelphiDoom.Decl.Material.ImageNames in '..\IdTech4\Decl\DelphiDoom.Decl.Material.ImageNames.pas',
  delphidoom.decl.material.imagenamer in '..\IdTech4\Decl\delphidoom.decl.material.imagenamer.pas',
  DelphiDoom.Decl.Material in '..\IdTech4\Decl\DelphiDoom.Decl.Material.pas',
  DelphiDoom.Decl.Particle.Types in '..\IdTech4\Decl\DelphiDoom.Decl.Particle.Types.pas',
  DelphiDoom.Decl.Particle.Intf in '..\IdTech4\Decl\DelphiDoom.Decl.Particle.Intf.pas',
  DelphiDoom.Decl.Particle.Generator in '..\IdTech4\Decl\DelphiDoom.Decl.Particle.Generator.pas',
  DelphiDoom.Decl.Particle.ModelBuilder in '..\IdTech4\Decl\DelphiDoom.Decl.Particle.ModelBuilder.pas',
  DelphiDoom.Decl.Particle.StageParser in '..\IdTech4\Decl\DelphiDoom.Decl.Particle.StageParser.pas',
  DelphiDoom.Decl.Particle.Writer in '..\IdTech4\Decl\DelphiDoom.Decl.Particle.Writer.pas',
  DelphiDoom.Decl.Particle in '..\IdTech4\Decl\DelphiDoom.Decl.Particle.pas',
  DelphiDoom.Decl.Particle.Registration in '..\IdTech4\Decl\DelphiDoom.Decl.Particle.Registration.pas',
  DelphiDoom.Decl.Fx.Types in '..\IdTech4\Decl\DelphiDoom.Decl.Fx.Types.pas',
  DelphiDoom.Decl.Fx.Intf in '..\IdTech4\Decl\DelphiDoom.Decl.Fx.Intf.pas',
  DelphiDoom.Decl.Fx.ActionParser in '..\IdTech4\Decl\DelphiDoom.Decl.Fx.ActionParser.pas',
  DelphiDoom.Decl.Fx in '..\IdTech4\Decl\DelphiDoom.Decl.Fx.pas',
  DelphiDoom.Decl.Fx.Registration in '..\IdTech4\Decl\DelphiDoom.Decl.Fx.Registration.pas',
  DelphiDoom.Decl.ArticulatedFigure.Types in '..\IdTech4\Decl\DelphiDoom.Decl.ArticulatedFigure.Types.pas',
  DelphiDoom.Decl.ArticulatedFigure.Intf in '..\IdTech4\Decl\DelphiDoom.Decl.ArticulatedFigure.Intf.pas',
  DelphiDoom.Decl.ArticulatedFigure.Contents in '..\IdTech4\Decl\DelphiDoom.Decl.ArticulatedFigure.Contents.pas',
  DelphiDoom.Decl.ArticulatedFigure.VectorParser in '..\IdTech4\Decl\DelphiDoom.Decl.ArticulatedFigure.VectorParser.pas',
  DelphiDoom.Decl.ArticulatedFigure.BodyParser in '..\IdTech4\Decl\DelphiDoom.Decl.ArticulatedFigure.BodyParser.pas',
  DelphiDoom.Decl.ArticulatedFigure.ConstraintParser in '..\IdTech4\Decl\DelphiDoom.Decl.ArticulatedFigure.ConstraintParser.pas',
  DelphiDoom.Decl.ArticulatedFigure.SettingsParser in '..\IdTech4\Decl\DelphiDoom.Decl.ArticulatedFigure.SettingsParser.pas',
  DelphiDoom.Decl.ArticulatedFigure.Writer in '..\IdTech4\Decl\DelphiDoom.Decl.ArticulatedFigure.Writer.pas',
  DelphiDoom.Decl.ArticulatedFigure.Finisher in '..\IdTech4\Decl\DelphiDoom.Decl.ArticulatedFigure.Finisher.pas',
  DelphiDoom.Decl.ArticulatedFigure in '..\IdTech4\Decl\DelphiDoom.Decl.ArticulatedFigure.pas',
  DelphiDoom.Decl.ArticulatedFigure.Registration in '..\IdTech4\Decl\DelphiDoom.Decl.ArticulatedFigure.Registration.pas',
  DelphiDoom.Decl.Sound.Types in '..\IdTech4\Decl\DelphiDoom.Decl.Sound.Types.pas',
  DelphiDoom.Decl.Sound.Intf in '..\IdTech4\Decl\DelphiDoom.Decl.Sound.Intf.pas',
  DelphiDoom.Decl.Sound.NameCatalog in '..\IdTech4\Decl\DelphiDoom.Decl.Sound.NameCatalog.pas',
  DelphiDoom.Decl.Sound.Parser in '..\IdTech4\Decl\DelphiDoom.Decl.Sound.Parser.pas',
  DelphiDoom.Decl.Sound in '..\IdTech4\Decl\DelphiDoom.Decl.Sound.pas',
  DelphiDoom.Decl.Sound.Registration in '..\IdTech4\Decl\DelphiDoom.Decl.Sound.Registration.pas',
  DelphiDoom.Decl.FileScanner.Intf in '..\IdTech4\Decl\DelphiDoom.Decl.FileScanner.Intf.pas',
  DelphiDoom.Decl.Q3Shader.Types in '..\IdTech4\Decl\DelphiDoom.Decl.Q3Shader.Types.pas',
  DelphiDoom.Decl.Q3Shader.Intf in '..\IdTech4\Decl\DelphiDoom.Decl.Q3Shader.Intf.pas',
  DelphiDoom.Decl.Q3Shader.Tokenizer in '..\IdTech4\Decl\DelphiDoom.Decl.Q3Shader.Tokenizer.pas',
  DelphiDoom.Decl.Q3Shader.Context in '..\IdTech4\Decl\DelphiDoom.Decl.Q3Shader.Context.pas',
  DelphiDoom.Decl.Q3Shader.Names in '..\IdTech4\Decl\DelphiDoom.Decl.Q3Shader.Names.pas',
  DelphiDoom.Decl.Q3Shader.ValueParser in '..\IdTech4\Decl\DelphiDoom.Decl.Q3Shader.ValueParser.pas',
  DelphiDoom.Decl.Q3Shader.TexModParser in '..\IdTech4\Decl\DelphiDoom.Decl.Q3Shader.TexModParser.pas',
  DelphiDoom.Decl.Q3Shader.StageParser in '..\IdTech4\Decl\DelphiDoom.Decl.Q3Shader.StageParser.pas',
  DelphiDoom.Decl.Q3Shader.DeformParser in '..\IdTech4\Decl\DelphiDoom.Decl.Q3Shader.DeformParser.pas',
  DelphiDoom.Decl.Q3Shader.Parser in '..\IdTech4\Decl\DelphiDoom.Decl.Q3Shader.Parser.pas',
  DelphiDoom.Decl.Q3Shader.Finisher in '..\IdTech4\Decl\DelphiDoom.Decl.Q3Shader.Finisher.pas',
  DelphiDoom.Decl.Q3Shader.VertexLightCollapse in '..\IdTech4\Decl\DelphiDoom.Decl.Q3Shader.VertexLightCollapse.pas',
  DelphiDoom.Decl.Q3Shader.MultitextureCollapse in '..\IdTech4\Decl\DelphiDoom.Decl.Q3Shader.MultitextureCollapse.pas',
  DelphiDoom.Decl.Q3Shader.Compressor in '..\IdTech4\Decl\DelphiDoom.Decl.Q3Shader.Compressor.pas',
  DelphiDoom.Decl.Q3Shader.FileScanner in '..\IdTech4\Decl\DelphiDoom.Decl.Q3Shader.FileScanner.pas',
  DelphiDoom.Decl.Q3Shader in '..\IdTech4\Decl\DelphiDoom.Decl.Q3Shader.pas',
  DelphiDoom.Decl.Q3Shader.DeclType in '..\IdTech4\Decl\DelphiDoom.Decl.Q3Shader.DeclType.pas',
  DelphiDoom.Decl.Q3Shader.Registration in '..\IdTech4\Decl\DelphiDoom.Decl.Q3Shader.Registration.pas',
  DelphiDoom.Decl.Q3Shader.Calc.Types in '..\IdTech4\Decl\DelphiDoom.Decl.Q3Shader.Calc.Types.pas',
  DelphiDoom.Decl.Q3Shader.Calc.FloatMask in '..\IdTech4\Decl\DelphiDoom.Decl.Q3Shader.Calc.FloatMask.pas',
  DelphiDoom.Decl.Q3Shader.Calc.FuncTables in '..\IdTech4\Decl\DelphiDoom.Decl.Q3Shader.Calc.FuncTables.pas',
  DelphiDoom.Decl.Q3Shader.Calc.Noise in '..\IdTech4\Decl\DelphiDoom.Decl.Q3Shader.Calc.Noise.pas',
  DelphiDoom.Decl.Q3Shader.Calc.WaveEvaluator in '..\IdTech4\Decl\DelphiDoom.Decl.Q3Shader.Calc.WaveEvaluator.pas',
  DelphiDoom.Decl.Q3Shader.Calc.ColorCalc in '..\IdTech4\Decl\DelphiDoom.Decl.Q3Shader.Calc.ColorCalc.pas',
  DelphiDoom.Decl.Q3Shader.Calc.TexCoordCalc in '..\IdTech4\Decl\DelphiDoom.Decl.Q3Shader.Calc.TexCoordCalc.pas',
  DelphiDoom.Collision.Q3.Types in '..\IdTech4\Collision\DelphiDoom.Collision.Q3.Types.pas',
  DelphiDoom.Collision.Q3.VectorMath in '..\IdTech4\Collision\DelphiDoom.Collision.Q3.VectorMath.pas',
  DelphiDoom.Decl.Q3Shader.Calc.QuadStamp in '..\IdTech4\Decl\DelphiDoom.Decl.Q3Shader.Calc.QuadStamp.pas',
  DelphiDoom.Decl.Q3Shader.Calc.SpriteDeform in '..\IdTech4\Decl\DelphiDoom.Decl.Q3Shader.Calc.SpriteDeform.pas',
  DelphiDoom.Decl.Q3Shader.Calc.ShadowDeform in '..\IdTech4\Decl\DelphiDoom.Decl.Q3Shader.Calc.ShadowDeform.pas',
  DelphiDoom.Decl.Q3Shader.Calc.FogCalc in '..\IdTech4\Decl\DelphiDoom.Decl.Q3Shader.Calc.FogCalc.pas',
  DelphiDoom.Decl.Q3Shader.Calc.LightCalc in '..\IdTech4\Decl\DelphiDoom.Decl.Q3Shader.Calc.LightCalc.pas',
  DelphiDoom.Decl.Q3Shader.Calc.DeformCalc in '..\IdTech4\Decl\DelphiDoom.Decl.Q3Shader.Calc.DeformCalc.pas',
  DelphiDoom.Decl.Q3Shader.Calc.Intf in '..\IdTech4\Decl\DelphiDoom.Decl.Q3Shader.Calc.Intf.pas',
  DelphiDoom.Decl.Q3Shader.Calc.Remapper in '..\IdTech4\Decl\DelphiDoom.Decl.Q3Shader.Calc.Remapper.pas',
  DelphiDoom.Decl.Q3Shader.Calc.Kit in '..\IdTech4\Decl\DelphiDoom.Decl.Q3Shader.Calc.Kit.pas',
  DelphiDoom.Decl.Q3Shader.Calc.StageColors in '..\IdTech4\Decl\DelphiDoom.Decl.Q3Shader.Calc.StageColors.pas',
  DelphiDoom.Decl.StandardTypes in '..\IdTech4\Decl\DelphiDoom.Decl.StandardTypes.pas',
  DelphiDoom.Decl.Source.GameFs in '..\IdTech4\Decl\DelphiDoom.Decl.Source.GameFs.pas',
  DelphiDoom.Decl.Console.Intf in '..\IdTech4\Decl\DelphiDoom.Decl.Console.Intf.pas',
  DelphiDoom.Decl.Console.TypeCommands in '..\IdTech4\Decl\DelphiDoom.Decl.Console.TypeCommands.pas',
  DelphiDoom.Decl.Huffman.Frequencies in '..\IdTech4\Decl\DelphiDoom.Decl.Huffman.Frequencies.pas',
  DelphiDoom.Decl.Console.ShowCVar in '..\IdTech4\Decl\DelphiDoom.Decl.Console.ShowCVar.pas',
  DelphiDoom.Decl.Console.Commands in '..\IdTech4\Decl\DelphiDoom.Decl.Console.Commands.pas',
  DelphiDoom.Decl.Factory in '..\IdTech4\Decl\DelphiDoom.Decl.Factory.pas',
  DelphiDoom.Tests.Scanner.IdFakes in 'Source\DelphiDoom.Tests.Scanner.IdFakes.pas',
  DelphiDoom.Tests.Decl.Support in 'Source\DelphiDoom.Tests.Decl.Support.pas',
  DelphiDoom.Tests.Decl.Source in 'Source\DelphiDoom.Tests.Decl.Source.pas',
  DelphiDoom.Tests.Decl.Manager in 'Source\DelphiDoom.Tests.Decl.Manager.pas',
  DelphiDoom.Tests.Decl.Types in 'Source\DelphiDoom.Tests.Decl.Types.pas',
  DelphiDoom.Tests.Decl.EntityDef in 'Source\DelphiDoom.Tests.Decl.EntityDef.pas',
  DelphiDoom.Tests.Decl.Pda in 'Source\DelphiDoom.Tests.Decl.Pda.pas',
  DelphiDoom.Tests.Decl.Golden in 'Source\DelphiDoom.Tests.Decl.Golden.pas',
  DelphiDoom.Tests.Decl.MaterialSupport in 'Source\DelphiDoom.Tests.Decl.MaterialSupport.pas',
  DelphiDoom.Tests.Decl.MaterialExpressions in 'Source\DelphiDoom.Tests.Decl.MaterialExpressions.pas',
  DelphiDoom.Tests.Decl.Material in 'Source\DelphiDoom.Tests.Decl.Material.pas',
  DelphiDoom.Tests.Decl.MaterialGolden in 'Source\DelphiDoom.Tests.Decl.MaterialGolden.pas',
  DelphiDoom.Tests.Decl.EffectsSupport in 'Source\DelphiDoom.Tests.Decl.EffectsSupport.pas',
  DelphiDoom.Tests.Decl.EffectsGolden in 'Source\DelphiDoom.Tests.Decl.EffectsGolden.pas',
  DelphiDoom.Tests.Decl.Effects in 'Source\DelphiDoom.Tests.Decl.Effects.pas',
  DelphiDoom.Tests.Decl.ParticleModel in 'Source\DelphiDoom.Tests.Decl.ParticleModel.pas',
  DelphiDoom.Tests.Decl.Q3Shader in 'Source\DelphiDoom.Tests.Decl.Q3Shader.pas',
  DelphiDoom.Tests.Decl.Q3ShaderGolden in 'Source\DelphiDoom.Tests.Decl.Q3ShaderGolden.pas',
  DelphiDoom.Tests.Decl.Q3ShaderCalcSupport in 'Source\DelphiDoom.Tests.Decl.Q3ShaderCalcSupport.pas',
  DelphiDoom.Tests.Decl.Q3ShaderCollapse in 'Source\DelphiDoom.Tests.Decl.Q3ShaderCollapse.pas',
  DelphiDoom.Tests.Decl.Q3ShaderCalcGolden in 'Source\DelphiDoom.Tests.Decl.Q3ShaderCalcGolden.pas',
  DelphiDoom.Tests.Decl.Q3ShaderSprites in 'Source\DelphiDoom.Tests.Decl.Q3ShaderSprites.pas',
  DelphiDoom.Tests.Decl.Q3ShaderCalc in 'Source\DelphiDoom.Tests.Decl.Q3ShaderCalc.pas',
  DelphiDoom.Tests.Decl.ArticulatedFigureSupport in 'Source\DelphiDoom.Tests.Decl.ArticulatedFigureSupport.pas',
  DelphiDoom.Tests.Decl.ArticulatedFigure in 'Source\DelphiDoom.Tests.Decl.ArticulatedFigure.pas',
  DelphiDoom.Tests.Decl.ArticulatedFigureGolden in 'Source\DelphiDoom.Tests.Decl.ArticulatedFigureGolden.pas',
  DelphiDoom.Tests.Decl.SoundSupport in 'Source\DelphiDoom.Tests.Decl.SoundSupport.pas',
  DelphiDoom.Tests.Decl.SoundGolden in 'Source\DelphiDoom.Tests.Decl.SoundGolden.pas',
  DelphiDoom.Tests.Decl.Sound in 'Source\DelphiDoom.Tests.Decl.Sound.pas',
  DelphiDoom.Tests.Wad.MemoryDisk in 'Source\DelphiDoom.Tests.Wad.MemoryDisk.pas',
  DelphiDoom.Tests.Wad.MemoryWriteDisk in 'Source\DelphiDoom.Tests.Wad.MemoryWriteDisk.pas',
  DelphiDoom.Tests.Decl.GameFileSource in 'Source\DelphiDoom.Tests.Decl.GameFileSource.pas',
  DelphiDoom.Tests.Decl.GameFsManager in 'Source\DelphiDoom.Tests.Decl.GameFsManager.pas',
  DelphiDoom.Tests.Decl.ConsoleCommands in 'Source\DelphiDoom.Tests.Decl.ConsoleCommands.pas',
  DelphiDoom.Tests.Decl.HuffmanFrequencies in 'Source\DelphiDoom.Tests.Decl.HuffmanFrequencies.pas',
  DelphiDoom.Tests.Decl.ShowCVar in 'Source\DelphiDoom.Tests.Decl.ShowCVar.pas',
  DelphiDoom.Tests.Decl.MaterialSave in 'Source\DelphiDoom.Tests.Decl.MaterialSave.pas';

var
  Runner: ITestRunner;
  Results: IRunResults;
  Logger: ITestLogger;
  NUnitLogger: ITestLogger;

begin
  try
    TDUnitX.CheckCommandLine;
    Runner := TDUnitX.CreateRunner;
    Runner.UseRTTI := True;
    Runner.FailsOnNoAsserts := False;

    Logger := TDUnitXConsoleLogger.Create(True);
    Runner.AddLogger(Logger);
    NUnitLogger := TDUnitXXMLNUnitFileLogger.Create(TDUnitX.Options.XMLOutputFile);
    Runner.AddLogger(NUnitLogger);

    Results := Runner.Execute;
    if not Results.AllPassed then
      System.ExitCode := EXIT_ERRORS;

{$IFNDEF CI}
    if TDUnitX.Options.ExitBehavior = TDUnitXExitBehavior.Pause then
    begin
      System.Write('Done.. press <Enter> key to quit.');
      System.Readln;
    end;
{$ENDIF}
  except
    on E: Exception do
      System.Writeln(E.ClassName, ': ', E.Message);
  end;
end.
