program Mike5IntervalTrainer;

uses
  System.StartUpCopy,
  FMX.Forms,
  Mike5.MainForm in 'Forms\Mike5.MainForm.pas' {MainForm},
  Mike5.Model in 'Source\Mike5.Model.pas',
  Mike5.Storage.SQLite in 'Source\Mike5.Storage.SQLite.pas';

begin
  Application.Initialize;
  Application.CreateForm(TMainForm, MainForm);
  Application.Run;
end.
