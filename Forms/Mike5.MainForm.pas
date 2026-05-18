unit Mike5.MainForm;

interface

uses
  System.Classes,
  System.Generics.Collections,
  System.SysUtils,
  System.UITypes,
  FMX.Controls,
  FMX.Controls.Presentation,
  FMX.Edit,
  FMX.Forms,
  FMX.Graphics,
  FMX.Layouts,
  FMX.ListBox,
  FMX.Objects,
  FMX.StdCtrls,
  FMX.TabControl,
  FMX.Types,
  Mike5.Model,
  Mike5.Storage.SQLite;

type
  TMainForm = class(TForm)
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormResize(Sender: TObject);
  private
    FStore: TWorkoutStore;
    FProfiles: TObjectList<TIntervalProfile>;
    FExercises: TObjectList<TExercise>;
    FWeeks: TObjectList<TTrainingWeek>;
    FWeekDays: TObjectList<TTrainingDay>;
    FActiveProfile: TIntervalProfile;
    FActiveExercise: TExercise;
    FActiveWeek: TTrainingWeek;
    FActiveDay: TTrainingDay;
    FTimer: TTimer;
    FPhase: TWorkoutPhase;
    FCurrentSet: Integer;
    FRemainingSeconds: Integer;
    FPhaseTotalSeconds: Integer;
    FRunning: Boolean;

    FRoot: TLayout;
    FMainTabs: TTabControl;
    FTabControl: TTabControl;
    FTitleLabel: TLabel;
    FSubtitleLabel: TLabel;
    FExerciseLabel: TLabel;
    FInfoLabel: TLabel;
    FSummaryLabel: TLabel;
    FSetLabel: TLabel;
    FPhaseLabel: TLabel;
    FCountdownLabel: TLabel;
    FWorkoutPanel: TRectangle;
    FTimerPanel: TRectangle;
    FWorkoutInfoPanel: TRectangle;
    FStartLayout: TLayout;
    FWeekCombo: TComboBox;
    FDayButtonLayout: TLayout;
    FDayButtons: array[1..7] of TButton;
    FMuscleLabel: TLabel;
    FInfoIntervalValueLabel: TLabel;
    FInfoTutValueLabel: TLabel;
    FInfoTotalValueLabel: TLabel;
    FProgress: TProgressBar;
    FStartPauseButton: TButton;
    FRestartButton: TButton;
    FSaveButton: TButton;
    FAddButton: TButton;
    FDeleteButton: TButton;
    FNameEdit: TEdit;
    FWorkEdit: TEdit;
    FRestEdit: TEdit;
    FSetEdit: TEdit;
    FMinSetEdit: TEdit;
    FDurationWeeksEdit: TEdit;
    FBaseWeeksEdit: TEdit;
    FProgressionWeeksEdit: TEdit;
    FSledEdit: TEdit;
    FDifficultyEdit: TEdit;
    FNotesEdit: TEdit;
    FExerciseList: TListBox;
    FExerciseNumberEdit: TEdit;
    FExerciseTitleEdit: TEdit;
    FExerciseCategoryEdit: TEdit;
    FExercisePrimaryEdit: TEdit;
    FExerciseSecondaryEdit: TEdit;
    FExerciseSledEdit: TEdit;
    FExercisePageEdit: TEdit;
    FExerciseImageEdit: TEdit;
    FExerciseCableCheck: TCheckBox;
    FExerciseBlockerCheck: TCheckBox;
    FExerciseNotesEdit: TEdit;
    FExerciseSaveButton: TButton;
    FExerciseAddButton: TButton;
    FExerciseDeleteButton: TButton;

    procedure BuildUi;
    procedure BuildHeader(const Parent: TFmxObject);
    procedure BuildWorkoutArea(const Parent: TFmxObject);
    procedure BuildSettingsArea(const Parent: TFmxObject);
    procedure BuildExerciseArea(const Parent: TFmxObject);
    procedure LoadProfiles;
    procedure LoadExercises;
    procedure LoadWeeks;
    procedure LoadWeekDays(const Week: TTrainingWeek);
    procedure RebuildTabs;
    procedure RebuildExerciseCombo;
    procedure RebuildExerciseList;
    procedure RebuildWeekCombo;
    procedure RebuildDayButtons;
    procedure SelectProfile(const Profile: TIntervalProfile);
    procedure SelectExercise(const Exercise: TExercise);
    procedure SelectWeek(const Week: TTrainingWeek);
    procedure SelectDay(const Day: TTrainingDay);
    procedure ExerciseFromInputs(const Exercise: TExercise);
    procedure InputsFromExercise(const Exercise: TExercise);
    function FindExerciseByID(const ExerciseID: Integer): TExercise;
    function FindProfileByID(const ProfileID: Integer): TIntervalProfile;
    procedure ProfileFromInputs(const Profile: TIntervalProfile);
    procedure InputsFromProfile(const Profile: TIntervalProfile);
    procedure ResetTimerState;
    procedure StartWorkout;
    procedure PauseWorkout;
    procedure ResumeWorkout;
    procedure FinishWorkout;
    procedure NextPhase;
    procedure RefreshWorkoutLabels;
    procedure SaveActiveProfile;

    procedure TabChanged(Sender: TObject);
    procedure TimerTick(Sender: TObject);
    procedure StartPauseClicked(Sender: TObject);
    procedure RestartClicked(Sender: TObject);
    procedure SaveClicked(Sender: TObject);
    procedure AddClicked(Sender: TObject);
    procedure DeleteClicked(Sender: TObject);
    procedure ExerciseListChanged(Sender: TObject);
    procedure ExerciseSaveClicked(Sender: TObject);
    procedure ExerciseAddClicked(Sender: TObject);
    procedure ExerciseDeleteClicked(Sender: TObject);
    procedure WeekComboChanged(Sender: TObject);
    procedure DayButtonClicked(Sender: TObject);

    function CreateLabel(const Parent: TFmxObject; const Text: string; const FontSize: Single;
      const Color: TAlphaColor; const Bold: Boolean = False): TLabel;
    function CreateEdit(const Parent: TFmxObject; const Prompt: string): TEdit;
    function AddSettingEdit(const Parent: TFmxObject; const Caption, Prompt: string): TEdit;
    function ActiveProfileIndex: Integer;
    function SafeInt(const Edit: TEdit; const DefaultValue, MinValue, MaxValue: Integer): Integer;
    function SafeFloat(const Edit: TEdit; const DefaultValue, MinValue, MaxValue: Double): Double;
    procedure ApplyResponsiveLayout;
  public
  end;

var
  MainForm: TMainForm;

implementation

{$R *.fmx}

uses
  System.Math;

const
  ColorBackground: TAlphaColor = $FFF7F7F5;
  ColorInk: TAlphaColor = $FF080808;
  ColorMuted: TAlphaColor = $FF8E8E93;
  ColorPanel: TAlphaColor = $FFFFFFFF;
  ColorPanelSoft: TAlphaColor = $FFF1F1F4;
  ColorAccent: TAlphaColor = $FF5147E8;
  ColorAccent2: TAlphaColor = $FFFFC400;
  ColorDanger: TAlphaColor = $FFE94B5B;

procedure TMainForm.AddClicked(Sender: TObject);
var
  Profile: TIntervalProfile;
begin
  Profile := TIntervalProfile.Create;
  Profile.Name := Format('INTERVALL %d', [FProfiles.Count + 1]);
  Profile.ExerciseID := 0;
  Profile.ExerciseName := '';
  Profile.Category := 'BIG5';
  Profile.DurationWeeks := 5;
  Profile.BaseWeeks := 3;
  Profile.ProgressionWeeks := 2;
  Profile.WorkSeconds := 50;
  Profile.RestSeconds := 80;
  Profile.MinSetCount := 2;
  Profile.SetCount := 3;
  Profile.SledHeightCm := 23;
  Profile.Difficulty := 3;
  FStore.SaveProfile(Profile);
  FProfiles.Add(Profile);
  RebuildTabs;
  FTabControl.TabIndex := FProfiles.Count - 1;
  SelectProfile(Profile);
end;

function TMainForm.ActiveProfileIndex: Integer;
begin
  Result := FProfiles.IndexOf(FActiveProfile);
end;

procedure TMainForm.ApplyResponsiveLayout;
var
  IsNarrow: Boolean;
  InnerWidth: Single;
  ButtonWidth: Single;
  I: Integer;
begin
  IsNarrow := ClientWidth < 760;

  if FRoot <> nil then
  begin
    if IsNarrow then
    begin
      FRoot.Padding.Left := 14;
      FRoot.Padding.Top := 12;
      FRoot.Padding.Right := 14;
      FRoot.Padding.Bottom := 12;
      FSubtitleLabel.Visible := False;
    end
    else
    begin
      FRoot.Padding.Left := 42;
      FRoot.Padding.Top := 30;
      FRoot.Padding.Right := 42;
      FRoot.Padding.Bottom := 30;
      FSubtitleLabel.Visible := True;
    end;
  end;

  InnerWidth := Max(300, ClientWidth - IfThen(IsNarrow, 56, 140));
  if FTimerPanel <> nil then
  begin
    FTimerPanel.Width := Min(610, InnerWidth);
    if IsNarrow then
      FTimerPanel.Position.Y := 286
    else
      FTimerPanel.Position.Y := 270;
    FProgress.Width := FTimerPanel.Width - 58;
    FStartLayout.Width := FTimerPanel.Width - 58;
    FCountdownLabel.Position.X := FTimerPanel.Width - 152;
    ButtonWidth := (FStartLayout.Width - 16) / 2;
    FStartPauseButton.Width := ButtonWidth;
    FRestartButton.Width := ButtonWidth;
  end;

  if FWorkoutInfoPanel <> nil then
  begin
    FWorkoutInfoPanel.Width := Min(610, InnerWidth);
    if IsNarrow then
      FWorkoutInfoPanel.Position.Y := 570
    else
      FWorkoutInfoPanel.Position.Y := 554;
    FInfoIntervalValueLabel.Position.X := Max(170, FWorkoutInfoPanel.Width - 330);
    FInfoTutValueLabel.Position.X := FInfoIntervalValueLabel.Position.X;
    FInfoTotalValueLabel.Position.X := FInfoIntervalValueLabel.Position.X;
    FInfoIntervalValueLabel.Width := FWorkoutInfoPanel.Width - FInfoIntervalValueLabel.Position.X - 24;
    FInfoTutValueLabel.Width := FInfoIntervalValueLabel.Width;
    FInfoTotalValueLabel.Width := FInfoIntervalValueLabel.Width;
  end;

  if FExerciseLabel <> nil then
    FExerciseLabel.Width := InnerWidth;
  if FInfoLabel <> nil then
    FInfoLabel.Width := InnerWidth;
  if FMuscleLabel <> nil then
    FMuscleLabel.Width := InnerWidth;

  if FDayButtonLayout <> nil then
  begin
    FDayButtonLayout.Width := Min(610, InnerWidth);
    for I := 1 to 7 do
      if FDayButtons[I] <> nil then
      begin
        FDayButtons[I].Width := Max(42, (FDayButtonLayout.Width - 36) / 7);
        FDayButtons[I].Position.X := (I - 1) * (FDayButtons[I].Width + 6);
      end;
  end;

  if FExerciseList <> nil then
  begin
    if IsNarrow then
    begin
      FExerciseList.Align := TAlignLayout.Top;
      FExerciseList.Width := 0;
      FExerciseList.Height := 180;
      FExerciseList.Margins.Right := 0;
      FExerciseList.Margins.Bottom := 14;
    end
    else
    begin
      FExerciseList.Align := TAlignLayout.Left;
      FExerciseList.Width := 320;
      FExerciseList.Height := 0;
      FExerciseList.Margins.Right := 18;
      FExerciseList.Margins.Bottom := 0;
    end;
  end;
end;

procedure TMainForm.BuildHeader(const Parent: TFmxObject);
var
  Header: TLayout;
begin
  Header := TLayout.Create(Self);
  Header.Parent := Parent;
  Header.Align := TAlignLayout.Top;
  Header.Height := 128;

  FTitleLabel := CreateLabel(Header, 'MIKE5 INTERVAL TRAINER', 30, ColorInk, True);
  FTitleLabel.Position.X := 0;
  FTitleLabel.Position.Y := 12;
  FTitleLabel.Width := 520;

  FSubtitleLabel := CreateLabel(Header,
    'Konfigurierbare Intervallserien mit Arbeitszeit, Pause, Saetzen, Schlittenhoehe und Schwierigkeit.',
    15, ColorMuted);
  FSubtitleLabel.Position.X := 2;
  FSubtitleLabel.Position.Y := 54;
  FSubtitleLabel.Width := 840;

  FTabControl := TTabControl.Create(Self);
  FTabControl.Parent := Header;
  FTabControl.Align := TAlignLayout.Bottom;
  FTabControl.Height := 46;
  FTabControl.OnChange := TabChanged;
end;

procedure TMainForm.BuildSettingsArea(const Parent: TFmxObject);
var
  Panel: TRectangle;
  Title: TLabel;
  Stack: TVertScrollBox;
  Buttons: TLayout;
begin
  Panel := TRectangle.Create(Self);
  Panel.Parent := Parent;
  Panel.Align := TAlignLayout.Client;
  Panel.Fill.Color := ColorPanel;
  Panel.Stroke.Color := $FFE5E5EA;
  Panel.XRadius := 18;
  Panel.YRadius := 18;

  Title := CreateLabel(Panel, 'EINSTELLUNGEN', 18, ColorInk, True);
  Title.Position.X := 24;
  Title.Position.Y := 22;
  Title.Width := 260;

  Stack := TVertScrollBox.Create(Self);
  Stack.Parent := Panel;
  Stack.Align := TAlignLayout.Client;
  Stack.Margins.Left := 24;
  Stack.Margins.Top := 62;
  Stack.Margins.Right := 24;
  Stack.Margins.Bottom := 126;
  Stack.ShowScrollBars := True;

  FNameEdit := AddSettingEdit(Stack, 'Tab / Serie', 'z.B. BIG 5');
  FDurationWeeksEdit := AddSettingEdit(Stack, 'Laufzeit Wochen', '5');
  FBaseWeeksEdit := AddSettingEdit(Stack, 'Basisphase Wochen', '3');
  FProgressionWeeksEdit := AddSettingEdit(Stack, 'Steigerung Wochen', '2');
  FMinSetEdit := AddSettingEdit(Stack, 'Saetze von', '2');
  FSetEdit := AddSettingEdit(Stack, 'Saetze bis', '3');
  FWorkEdit := AddSettingEdit(Stack, 'Training Sekunden', '50');
  FRestEdit := AddSettingEdit(Stack, 'Pause Sekunden', '80');
  FSledEdit := AddSettingEdit(Stack, 'Standard-Schlittenhoehe cm', '23');
  FDifficultyEdit := AddSettingEdit(Stack, 'Standard-Stufe / Schwierigkeit', '1-10');
  FNotesEdit := AddSettingEdit(Stack, 'Beschreibung / Mail-Notiz', 'optional');

  Buttons := TLayout.Create(Self);
  Buttons.Parent := Panel;
  Buttons.Align := TAlignLayout.Bottom;
  Buttons.Height := 112;
  Buttons.Padding.Left := 24;
  Buttons.Padding.Right := 24;
  Buttons.Padding.Bottom := 18;

  FSaveButton := TButton.Create(Self);
  FSaveButton.Parent := Buttons;
  FSaveButton.Align := TAlignLayout.Top;
  FSaveButton.Height := 44;
  FSaveButton.Margins.Bottom := 10;
  FSaveButton.Text := 'SPEICHERN';
  FSaveButton.OnClick := SaveClicked;

  FAddButton := TButton.Create(Self);
  FAddButton.Parent := Buttons;
  FAddButton.Align := TAlignLayout.Left;
  FAddButton.Width := 156;
  FAddButton.Height := 40;
  FAddButton.Text := 'NEUE SERIE';
  FAddButton.OnClick := AddClicked;

  FDeleteButton := TButton.Create(Self);
  FDeleteButton.Parent := Buttons;
  FDeleteButton.Align := TAlignLayout.Right;
  FDeleteButton.Width := 156;
  FDeleteButton.Height := 40;
  FDeleteButton.Text := 'LOESCHEN';
  FDeleteButton.OnClick := DeleteClicked;
end;

procedure TMainForm.BuildUi;
var
  WorkoutTab: TTabItem;
  SettingsTab: TTabItem;
  ExercisesTab: TTabItem;
begin
  Fill.Color := ColorBackground;

  FRoot := TLayout.Create(Self);
  FRoot.Parent := Self;
  FRoot.Align := TAlignLayout.Client;
  FRoot.Padding.Left := 42;
  FRoot.Padding.Top := 30;
  FRoot.Padding.Right := 42;
  FRoot.Padding.Bottom := 30;

  BuildHeader(FRoot);

  FMainTabs := TTabControl.Create(Self);
  FMainTabs.Parent := FRoot;
  FMainTabs.Align := TAlignLayout.Client;
  FMainTabs.Margins.Top := 20;

  WorkoutTab := TTabItem.Create(FMainTabs);
  WorkoutTab.Text := 'Training';
  WorkoutTab.Parent := FMainTabs;
  BuildWorkoutArea(WorkoutTab);

  SettingsTab := TTabItem.Create(FMainTabs);
  SettingsTab.Text := 'Intervalle';
  SettingsTab.Parent := FMainTabs;
  BuildSettingsArea(SettingsTab);

  ExercisesTab := TTabItem.Create(FMainTabs);
  ExercisesTab.Text := 'Uebungen';
  ExercisesTab.Parent := FMainTabs;
  BuildExerciseArea(ExercisesTab);

  FMainTabs.TabIndex := 0;
  ApplyResponsiveLayout;
end;

procedure TMainForm.BuildWorkoutArea(const Parent: TFmxObject);
var
  WorkTitle: TLabel;
  InfoTitle: TLabel;
  I: Integer;
begin
  FWorkoutPanel := TRectangle.Create(Self);
  FWorkoutPanel.Parent := Parent;
  FWorkoutPanel.Align := TAlignLayout.Client;
  FWorkoutPanel.Fill.Color := ColorPanel;
  FWorkoutPanel.Stroke.Color := $FFE5E5EA;
  FWorkoutPanel.XRadius := 18;
  FWorkoutPanel.YRadius := 18;

  FWeekCombo := TComboBox.Create(Self);
  FWeekCombo.Parent := FWorkoutPanel;
  FWeekCombo.Position.X := 28;
  FWeekCombo.Position.Y := 22;
  FWeekCombo.Width := 220;
  FWeekCombo.Height := 38;
  FWeekCombo.OnChange := WeekComboChanged;

  FDayButtonLayout := TLayout.Create(Self);
  FDayButtonLayout.Parent := FWorkoutPanel;
  FDayButtonLayout.Position.X := 28;
  FDayButtonLayout.Position.Y := 72;
  FDayButtonLayout.Width := 610;
  FDayButtonLayout.Height := 46;

  for I := 1 to 7 do
  begin
    FDayButtons[I] := TButton.Create(Self);
    FDayButtons[I].Parent := FDayButtonLayout;
    FDayButtons[I].Position.X := (I - 1) * 86;
    FDayButtons[I].Position.Y := 0;
    FDayButtons[I].Width := 76;
    FDayButtons[I].Height := 40;
    FDayButtons[I].Tag := I;
    FDayButtons[I].OnClick := DayButtonClicked;
  end;

  WorkTitle := CreateLabel(FWorkoutPanel, 'HEUTIGE UEBUNG', 17, ColorInk, True);
  WorkTitle.Position.X := 28;
  WorkTitle.Position.Y := 140;

  FExerciseLabel := CreateLabel(FWorkoutPanel, '', 24, ColorInk, True);
  FExerciseLabel.Position.X := 28;
  FExerciseLabel.Position.Y := 172;
  FExerciseLabel.Width := 600;

  FInfoLabel := CreateLabel(FWorkoutPanel, '', 15, ColorMuted);
  FInfoLabel.Position.X := 28;
  FInfoLabel.Position.Y := 208;
  FInfoLabel.Width := 600;

  FMuscleLabel := CreateLabel(FWorkoutPanel, '', 15, ColorAccent, True);
  FMuscleLabel.Position.X := 28;
  FMuscleLabel.Position.Y := 232;
  FMuscleLabel.Width := 600;

  FTimerPanel := TRectangle.Create(Self);
  FTimerPanel.Parent := FWorkoutPanel;
  FTimerPanel.Position.X := 28;
  FTimerPanel.Position.Y := 270;
  FTimerPanel.Width := 610;
  FTimerPanel.Height := 254;
  FTimerPanel.Fill.Color := ColorPanelSoft;
  FTimerPanel.Stroke.Kind := TBrushKind.None;
  FTimerPanel.XRadius := 20;
  FTimerPanel.YRadius := 20;

  FSummaryLabel := CreateLabel(FTimerPanel, '', 15, ColorMuted, True);
  FSummaryLabel.Position.X := 24;
  FSummaryLabel.Position.Y := 18;
  FSummaryLabel.Width := 350;

  FPhaseLabel := CreateLabel(FTimerPanel, 'BEREIT', 32, ColorInk, True);
  FPhaseLabel.Position.X := 24;
  FPhaseLabel.Position.Y := 48;
  FPhaseLabel.Width := 300;

  FSetLabel := CreateLabel(FTimerPanel, '', 16, ColorMuted, True);
  FSetLabel.Position.X := 26;
  FSetLabel.Position.Y := 94;
  FSetLabel.Width := 300;

  FCountdownLabel := CreateLabel(FTimerPanel, '00', 66, ColorInk, True);
  FCountdownLabel.TextSettings.HorzAlign := TTextAlign.Center;
  FCountdownLabel.Position.X := 458;
  FCountdownLabel.Position.Y := 34;
  FCountdownLabel.Width := 116;
  FCountdownLabel.Height := 92;

  FProgress := TProgressBar.Create(Self);
  FProgress.Parent := FTimerPanel;
  FProgress.Position.X := 24;
  FProgress.Position.Y := 150;
  FProgress.Width := 552;
  FProgress.Height := 12;
  FProgress.Min := 0;
  FProgress.Max := 100;
  FProgress.Value := 0;

  FStartLayout := TLayout.Create(Self);
  FStartLayout.Parent := FTimerPanel;
  FStartLayout.Position.X := 24;
  FStartLayout.Position.Y := 184;
  FStartLayout.Width := 552;
  FStartLayout.Height := 48;

  FStartPauseButton := TButton.Create(Self);
  FStartPauseButton.Parent := FStartLayout;
  FStartPauseButton.Align := TAlignLayout.Left;
  FStartPauseButton.Width := 264;
  FStartPauseButton.Text := 'WORKOUT STARTEN';
  FStartPauseButton.OnClick := StartPauseClicked;

  FRestartButton := TButton.Create(Self);
  FRestartButton.Parent := FStartLayout;
  FRestartButton.Align := TAlignLayout.Right;
  FRestartButton.Width := 264;
  FRestartButton.Text := 'NEUSTART';
  FRestartButton.OnClick := RestartClicked;

  FWorkoutInfoPanel := TRectangle.Create(Self);
  FWorkoutInfoPanel.Parent := FWorkoutPanel;
  FWorkoutInfoPanel.Position.X := 28;
  FWorkoutInfoPanel.Position.Y := 554;
  FWorkoutInfoPanel.Width := 610;
  FWorkoutInfoPanel.Height := 190;
  FWorkoutInfoPanel.Fill.Color := ColorPanel;
  FWorkoutInfoPanel.Stroke.Color := $FFE5E5EA;
  FWorkoutInfoPanel.XRadius := 14;
  FWorkoutInfoPanel.YRadius := 14;

  InfoTitle := CreateLabel(FWorkoutInfoPanel, 'INFORMATIONEN', 17, ColorInk, True);
  InfoTitle.Position.X := 22;
  InfoTitle.Position.Y := 18;

  with CreateLabel(FWorkoutInfoPanel, 'Intervall', 14, ColorInk, True) do
  begin
    Position.X := 22;
    Position.Y := 58;
    Width := 220;
  end;
  with CreateLabel(FWorkoutInfoPanel, 'Time under Tension', 14, ColorInk, True) do
  begin
    Position.X := 22;
    Position.Y := 96;
    Width := 220;
  end;
  with CreateLabel(FWorkoutInfoPanel, 'Gesamtzeit', 14, ColorInk, True) do
  begin
    Position.X := 22;
    Position.Y := 134;
    Width := 220;
  end;

  FInfoIntervalValueLabel := CreateLabel(FWorkoutInfoPanel, '', 14, ColorInk);
  FInfoIntervalValueLabel.TextSettings.HorzAlign := TTextAlign.Trailing;
  FInfoIntervalValueLabel.Position.X := 270;
  FInfoIntervalValueLabel.Position.Y := 58;
  FInfoIntervalValueLabel.Width := 300;

  FInfoTutValueLabel := CreateLabel(FWorkoutInfoPanel, '', 14, ColorInk);
  FInfoTutValueLabel.TextSettings.HorzAlign := TTextAlign.Trailing;
  FInfoTutValueLabel.Position.X := 270;
  FInfoTutValueLabel.Position.Y := 96;
  FInfoTutValueLabel.Width := 300;

  FInfoTotalValueLabel := CreateLabel(FWorkoutInfoPanel, '', 14, ColorInk);
  FInfoTotalValueLabel.TextSettings.HorzAlign := TTextAlign.Trailing;
  FInfoTotalValueLabel.Position.X := 270;
  FInfoTotalValueLabel.Position.Y := 134;
  FInfoTotalValueLabel.Width := 300;
end;

procedure TMainForm.BuildExerciseArea(const Parent: TFmxObject);
var
  Panel: TRectangle;
  Title: TLabel;
  Content: TLayout;
  Editor: TVertScrollBox;
  Buttons: TLayout;
begin
  Panel := TRectangle.Create(Self);
  Panel.Parent := Parent;
  Panel.Align := TAlignLayout.Client;
  Panel.Fill.Color := ColorPanel;
  Panel.Stroke.Color := $FFE5E5EA;
  Panel.XRadius := 18;
  Panel.YRadius := 18;

  Title := CreateLabel(Panel, 'UEBUNGEN VERWALTEN', 18, ColorInk, True);
  Title.Position.X := 24;
  Title.Position.Y := 22;
  Title.Width := 320;

  Content := TLayout.Create(Self);
  Content.Parent := Panel;
  Content.Align := TAlignLayout.Client;
  Content.Margins.Top := 62;
  Content.Margins.Left := 24;
  Content.Margins.Right := 24;
  Content.Margins.Bottom := 112;

  FExerciseList := TListBox.Create(Self);
  FExerciseList.Parent := Content;
  FExerciseList.Align := TAlignLayout.Left;
  FExerciseList.Width := 320;
  FExerciseList.Margins.Right := 18;
  FExerciseList.OnChange := ExerciseListChanged;

  Editor := TVertScrollBox.Create(Self);
  Editor.Parent := Content;
  Editor.Align := TAlignLayout.Client;
  Editor.ShowScrollBars := True;

  FExerciseNumberEdit := AddSettingEdit(Editor, 'Nummer', '25');
  FExerciseTitleEdit := AddSettingEdit(Editor, 'Titel', 'Bankdruecken / Brustdruecken');
  FExerciseCategoryEdit := AddSettingEdit(Editor, 'Kategorie', 'BIG5');
  FExercisePrimaryEdit := AddSettingEdit(Editor, 'Primaerer Muskel', 'Brust');
  FExerciseSecondaryEdit := AddSettingEdit(Editor, 'Sekundaerer Muskel', 'Trizeps');
  FExerciseSledEdit := AddSettingEdit(Editor, 'Standard-Schlittenhoehe cm', '23');
  FExercisePageEdit := AddSettingEdit(Editor, 'Webseite', 'https://eisenhorn.com/...');
  FExerciseImageEdit := AddSettingEdit(Editor, 'Bild-URL', 'https://...');

  FExerciseCableCheck := TCheckBox.Create(Self);
  FExerciseCableCheck.Parent := Editor;
  FExerciseCableCheck.Align := TAlignLayout.Top;
  FExerciseCableCheck.Height := 34;
  FExerciseCableCheck.Text := 'Kabelzug erforderlich';

  FExerciseBlockerCheck := TCheckBox.Create(Self);
  FExerciseBlockerCheck.Parent := Editor;
  FExerciseBlockerCheck.Align := TAlignLayout.Top;
  FExerciseBlockerCheck.Height := 34;
  FExerciseBlockerCheck.Text := 'Blocker erforderlich';

  FExerciseNotesEdit := AddSettingEdit(Editor, 'Notiz', 'optional');

  Buttons := TLayout.Create(Self);
  Buttons.Parent := Panel;
  Buttons.Align := TAlignLayout.Bottom;
  Buttons.Height := 94;
  Buttons.Padding.Left := 24;
  Buttons.Padding.Right := 24;
  Buttons.Padding.Bottom := 18;

  FExerciseSaveButton := TButton.Create(Self);
  FExerciseSaveButton.Parent := Buttons;
  FExerciseSaveButton.Align := TAlignLayout.Top;
  FExerciseSaveButton.Height := 40;
  FExerciseSaveButton.Margins.Bottom := 10;
  FExerciseSaveButton.Text := 'UEBUNG SPEICHERN';
  FExerciseSaveButton.OnClick := ExerciseSaveClicked;

  FExerciseAddButton := TButton.Create(Self);
  FExerciseAddButton.Parent := Buttons;
  FExerciseAddButton.Align := TAlignLayout.Left;
  FExerciseAddButton.Width := 156;
  FExerciseAddButton.Height := 36;
  FExerciseAddButton.Text := 'NEUE UEBUNG';
  FExerciseAddButton.OnClick := ExerciseAddClicked;

  FExerciseDeleteButton := TButton.Create(Self);
  FExerciseDeleteButton.Parent := Buttons;
  FExerciseDeleteButton.Align := TAlignLayout.Right;
  FExerciseDeleteButton.Width := 156;
  FExerciseDeleteButton.Height := 36;
  FExerciseDeleteButton.Text := 'LOESCHEN';
  FExerciseDeleteButton.OnClick := ExerciseDeleteClicked;
end;

function TMainForm.CreateEdit(const Parent: TFmxObject; const Prompt: string): TEdit;
begin
  Result := TEdit.Create(Self);
  Result.Parent := Parent;
  Result.Align := TAlignLayout.Top;
  Result.Height := 38;
  Result.Margins.Bottom := 12;
  Result.TextPrompt := Prompt;
end;

function TMainForm.AddSettingEdit(const Parent: TFmxObject; const Caption, Prompt: string): TEdit;
var
  LabelControl: TLabel;
begin
  LabelControl := CreateLabel(Parent, Caption, 12, ColorMuted, True);
  LabelControl.Align := TAlignLayout.Top;
  LabelControl.Height := 22;
  LabelControl.Margins.Top := 4;
  LabelControl.Margins.Bottom := 2;

  Result := CreateEdit(Parent, Prompt);
end;

function TMainForm.CreateLabel(const Parent: TFmxObject; const Text: string; const FontSize: Single;
  const Color: TAlphaColor; const Bold: Boolean): TLabel;
begin
  Result := TLabel.Create(Self);
  Result.Parent := Parent;
  Result.Text := Text;
  Result.StyledSettings := Result.StyledSettings - [TStyledSetting.Size, TStyledSetting.FontColor, TStyledSetting.Style];
  Result.TextSettings.Font.Size := FontSize;
  Result.TextSettings.FontColor := Color;
  if Bold then
    Result.TextSettings.Font.Style := [TFontStyle.fsBold];
  Result.Height := Ceil(FontSize * 1.6);
end;

procedure TMainForm.DeleteClicked(Sender: TObject);
var
  Index: Integer;
begin
  if (FActiveProfile = nil) or (FProfiles.Count <= 1) then
    Exit;

  Index := ActiveProfileIndex;
  FStore.DeleteProfile(FActiveProfile.ID);
  FProfiles.Delete(Index);
  RebuildTabs;
  if Index >= FProfiles.Count then
    Index := FProfiles.Count - 1;
  FTabControl.TabIndex := Index;
  SelectProfile(FProfiles[Index]);
end;

procedure TMainForm.ExerciseAddClicked(Sender: TObject);
var
  Exercise: TExercise;
begin
  Exercise := TExercise.Create;
  Exercise.Title := 'Neue Uebung';
  Exercise.Category := 'BIG5';
  FStore.SaveExercise(Exercise);
  FExercises.Add(Exercise);
  RebuildExerciseCombo;
  RebuildExerciseList;
  SelectExercise(Exercise);
end;

procedure TMainForm.ExerciseDeleteClicked(Sender: TObject);
var
  Index: Integer;
begin
  if (FActiveExercise = nil) or (FExercises.Count <= 1) then
    Exit;

  Index := FExercises.IndexOf(FActiveExercise);
  FStore.DeleteExercise(FActiveExercise.ID);
  FExercises.Delete(Index);
  RebuildExerciseCombo;
  RebuildExerciseList;

  if Index >= FExercises.Count then
    Index := FExercises.Count - 1;
  SelectExercise(FExercises[Index]);
end;

procedure TMainForm.DayButtonClicked(Sender: TObject);
var
  DayIndex: Integer;
  Day: TTrainingDay;
begin
  DayIndex := TButton(Sender).Tag;
  if FWeekDays = nil then
    Exit;

  for Day in FWeekDays do
    if Day.DayIndex = DayIndex then
    begin
      SelectDay(Day);
      Break;
    end;
end;

procedure TMainForm.ExerciseFromInputs(const Exercise: TExercise);
begin
  Exercise.ExerciseNumber := SafeInt(FExerciseNumberEdit, 0, 0, 9999);
  Exercise.Title := FExerciseTitleEdit.Text.Trim;
  if Exercise.Title = '' then
    Exercise.Title := 'Uebung';
  Exercise.Category := FExerciseCategoryEdit.Text.Trim;
  if Exercise.Category = '' then
    Exercise.Category := 'BIG5';
  Exercise.PrimaryMuscle := FExercisePrimaryEdit.Text.Trim;
  Exercise.SecondaryMuscle := FExerciseSecondaryEdit.Text.Trim;
  Exercise.DefaultSledHeightCm := SafeFloat(FExerciseSledEdit, 0, 0, 300);
  Exercise.PageUrl := FExercisePageEdit.Text.Trim;
  Exercise.ImageUrl := FExerciseImageEdit.Text.Trim;
  Exercise.NeedsCablePulley := FExerciseCableCheck.IsChecked;
  Exercise.NeedsBlocker := FExerciseBlockerCheck.IsChecked;
  Exercise.Notes := FExerciseNotesEdit.Text.Trim;
end;

procedure TMainForm.ExerciseListChanged(Sender: TObject);
begin
  if (FExerciseList.ItemIndex >= 0) and (FExerciseList.ItemIndex < FExercises.Count) then
    SelectExercise(FExercises[FExerciseList.ItemIndex]);
end;

procedure TMainForm.ExerciseSaveClicked(Sender: TObject);
var
  Index: Integer;
begin
  if FActiveExercise = nil then
    Exit;

  Index := FExercises.IndexOf(FActiveExercise);
  ExerciseFromInputs(FActiveExercise);
  FStore.SaveExercise(FActiveExercise);
  RebuildExerciseCombo;
  RebuildExerciseList;
  if (Index >= 0) and (Index < FExerciseList.Count) then
    FExerciseList.ItemIndex := Index;
end;

procedure TMainForm.WeekComboChanged(Sender: TObject);
begin
  if (FWeekCombo.ItemIndex >= 0) and (FWeekCombo.ItemIndex < FWeeks.Count) then
    SelectWeek(FWeeks[FWeekCombo.ItemIndex]);
end;

procedure TMainForm.FinishWorkout;
begin
  FTimer.Enabled := False;
  FRunning := False;
  FPhase := wpFinished;
  FRemainingSeconds := 0;
  RefreshWorkoutLabels;
end;

procedure TMainForm.FormCreate(Sender: TObject);
begin
  FPhase := wpReady;
  FCurrentSet := 1;

  FTimer := TTimer.Create(Self);
  FTimer.Interval := 1000;
  FTimer.OnTimer := TimerTick;

  FStore := TWorkoutStore.Create;
  FStore.Open;
  FStore.EnsureSchema;
  FStore.SeedDefaultsIfEmpty;

  BuildUi;
  LoadExercises;
  LoadProfiles;
  LoadWeeks;
end;

procedure TMainForm.FormDestroy(Sender: TObject);
begin
  FWeekDays.Free;
  FWeeks.Free;
  FExercises.Free;
  FProfiles.Free;
  FStore.Free;
end;

procedure TMainForm.FormResize(Sender: TObject);
begin
  ApplyResponsiveLayout;
end;

procedure TMainForm.InputsFromProfile(const Profile: TIntervalProfile);
begin
  if Profile = nil then
    Exit;

  FNameEdit.Text := Profile.Name;
  FDurationWeeksEdit.Text := Profile.DurationWeeks.ToString;
  FBaseWeeksEdit.Text := Profile.BaseWeeks.ToString;
  FProgressionWeeksEdit.Text := Profile.ProgressionWeeks.ToString;
  FWorkEdit.Text := Profile.WorkSeconds.ToString;
  FRestEdit.Text := Profile.RestSeconds.ToString;
  FMinSetEdit.Text := Profile.MinSetCount.ToString;
  FSetEdit.Text := Profile.SetCount.ToString;
  FSledEdit.Text := FormatFloat('0.##', Profile.SledHeightCm);
  FDifficultyEdit.Text := Profile.Difficulty.ToString;
  FNotesEdit.Text := Profile.Notes;
end;

procedure TMainForm.InputsFromExercise(const Exercise: TExercise);
begin
  if Exercise = nil then
    Exit;

  FExerciseNumberEdit.Text := Exercise.ExerciseNumber.ToString;
  FExerciseTitleEdit.Text := Exercise.Title;
  FExerciseCategoryEdit.Text := Exercise.Category;
  FExercisePrimaryEdit.Text := Exercise.PrimaryMuscle;
  FExerciseSecondaryEdit.Text := Exercise.SecondaryMuscle;
  FExerciseSledEdit.Text := FormatFloat('0.##', Exercise.DefaultSledHeightCm);
  FExercisePageEdit.Text := Exercise.PageUrl;
  FExerciseImageEdit.Text := Exercise.ImageUrl;
  FExerciseCableCheck.IsChecked := Exercise.NeedsCablePulley;
  FExerciseBlockerCheck.IsChecked := Exercise.NeedsBlocker;
  FExerciseNotesEdit.Text := Exercise.Notes;
end;

function TMainForm.FindExerciseByID(const ExerciseID: Integer): TExercise;
var
  Exercise: TExercise;
begin
  Result := nil;
  if FExercises = nil then
    Exit;

  for Exercise in FExercises do
    if Exercise.ID = ExerciseID then
      Exit(Exercise);
end;

function TMainForm.FindProfileByID(const ProfileID: Integer): TIntervalProfile;
var
  Profile: TIntervalProfile;
begin
  Result := nil;
  if FProfiles = nil then
    Exit;

  for Profile in FProfiles do
    if Profile.ID = ProfileID then
      Exit(Profile);
end;

procedure TMainForm.LoadExercises;
begin
  FExercises.Free;
  FExercises := FStore.LoadExercises;
  RebuildExerciseCombo;
  RebuildExerciseList;
  if FExercises.Count > 0 then
    SelectExercise(FExercises[0]);
end;

procedure TMainForm.LoadProfiles;
begin
  FProfiles.Free;
  FProfiles := FStore.LoadProfiles;
  RebuildTabs;
  if FProfiles.Count > 0 then
  begin
    FTabControl.TabIndex := 0;
    SelectProfile(FProfiles[0]);
  end;
end;

procedure TMainForm.LoadWeekDays(const Week: TTrainingWeek);
begin
  FWeekDays.Free;
  if Week = nil then
    FWeekDays := TObjectList<TTrainingDay>.Create(True)
  else
    FWeekDays := FStore.LoadWeekDays(Week.ID);
  RebuildDayButtons;
  if FWeekDays.Count > 0 then
    SelectDay(FWeekDays[0]);
end;

procedure TMainForm.LoadWeeks;
begin
  FWeeks.Free;
  FWeeks := FStore.LoadWeeks;
  RebuildWeekCombo;
  if FWeeks.Count > 0 then
    SelectWeek(FWeeks[0]);
end;

procedure TMainForm.NextPhase;
begin
  if FActiveProfile = nil then
    Exit;

  if FPhase = wpWork then
  begin
    if FCurrentSet >= FActiveProfile.SetCount then
    begin
      FinishWorkout;
      Exit;
    end;

    FPhase := wpRest;
    FRemainingSeconds := FActiveProfile.RestSeconds;
    FPhaseTotalSeconds := FActiveProfile.RestSeconds;
  end
  else if FPhase = wpRest then
  begin
    Inc(FCurrentSet);
    FPhase := wpWork;
    FRemainingSeconds := FActiveProfile.WorkSeconds;
    FPhaseTotalSeconds := FActiveProfile.WorkSeconds;
  end;

  RefreshWorkoutLabels;
end;

procedure TMainForm.PauseWorkout;
begin
  FTimer.Enabled := False;
  FRunning := False;
  FStartPauseButton.Text := 'FORTSETZEN';
end;

procedure TMainForm.ProfileFromInputs(const Profile: TIntervalProfile);
begin
  Profile.Name := FNameEdit.Text.Trim;
  if Profile.Name = '' then
    Profile.Name := 'SERIE';

  Profile.DurationWeeks := SafeInt(FDurationWeeksEdit, 5, 1, 52);
  Profile.BaseWeeks := SafeInt(FBaseWeeksEdit, 3, 0, Profile.DurationWeeks);
  Profile.ProgressionWeeks := SafeInt(FProgressionWeeksEdit, 2, 0, Profile.DurationWeeks);
  if Profile.BaseWeeks + Profile.ProgressionWeeks > Profile.DurationWeeks then
  begin
    Profile.ProgressionWeeks := Max(0, Profile.DurationWeeks - Profile.BaseWeeks);
    FProgressionWeeksEdit.Text := Profile.ProgressionWeeks.ToString;
  end;
  Profile.WorkSeconds := SafeInt(FWorkEdit, 50, 5, 3600);
  Profile.RestSeconds := SafeInt(FRestEdit, 80, 0, 3600);
  Profile.MinSetCount := SafeInt(FMinSetEdit, 2, 1, 99);
  Profile.SetCount := SafeInt(FSetEdit, 4, 1, 99);
  if Profile.MinSetCount > Profile.SetCount then
  begin
    Profile.MinSetCount := Profile.SetCount;
    FMinSetEdit.Text := Profile.MinSetCount.ToString;
  end;
  Profile.SledHeightCm := SafeFloat(FSledEdit, 23, 0, 300);
  Profile.Difficulty := SafeInt(FDifficultyEdit, 5, 1, 10);
  Profile.Notes := FNotesEdit.Text.Trim;
end;

procedure TMainForm.RebuildTabs;
var
  I: Integer;
  Tab: TTabItem;
begin
  if FTabControl = nil then
    Exit;

  FTabControl.BeginUpdate;
  try
    FTabControl.OnChange := nil;
    while FTabControl.TabCount > 0 do
      FTabControl.Tabs[0].Free;

    for I := 0 to FProfiles.Count - 1 do
    begin
      if FProfiles[I] = nil then
        Continue;

      Tab := TTabItem.Create(FTabControl);
      Tab.Text := FProfiles[I].Name;
      Tab.Parent := FTabControl;
    end;
  finally
    FTabControl.OnChange := TabChanged;
    FTabControl.EndUpdate;
  end;
end;

procedure TMainForm.RebuildExerciseCombo;
begin
  // Intervallprogramme sind bewusst nicht mehr an eine einzelne Uebung gekoppelt.
end;

procedure TMainForm.RebuildExerciseList;
var
  Exercise: TExercise;
  Item: TListBoxItem;
begin
  if FExerciseList = nil then
    Exit;

  FExerciseList.BeginUpdate;
  try
    FExerciseList.OnChange := nil;
    FExerciseList.Clear;
    for Exercise in FExercises do
    begin
      Item := TListBoxItem.Create(FExerciseList);
      Item.Text := Exercise.DisplayName;
      Item.Tag := Exercise.ID;
      FExerciseList.AddObject(Item);
    end;
  finally
    FExerciseList.OnChange := ExerciseListChanged;
    FExerciseList.EndUpdate;
  end;
end;

procedure TMainForm.RebuildDayButtons;
var
  I: Integer;
  Day: TTrainingDay;
begin
  for I := 1 to 7 do
  begin
    if FDayButtons[I] = nil then
      Continue;

    FDayButtons[I].Text := '';
    FDayButtons[I].Enabled := False;
  end;

  if FWeekDays = nil then
    Exit;

  for Day in FWeekDays do
    if (Day.DayIndex >= 1) and (Day.DayIndex <= 7) and (FDayButtons[Day.DayIndex] <> nil) then
    begin
      FDayButtons[Day.DayIndex].Text := Day.DayName + sLineBreak + Day.MuscleGroup;
      FDayButtons[Day.DayIndex].Enabled := not Day.IsRestDay;
    end;
end;

procedure TMainForm.RebuildWeekCombo;
var
  Week: TTrainingWeek;
  Item: TListBoxItem;
begin
  if FWeekCombo = nil then
    Exit;

  FWeekCombo.BeginUpdate;
  try
    FWeekCombo.OnChange := nil;
    FWeekCombo.Clear;
    for Week in FWeeks do
    begin
      Item := TListBoxItem.Create(FWeekCombo);
      Item.Text := Week.Name;
      Item.Tag := Week.ID;
      FWeekCombo.AddObject(Item);
    end;
  finally
    FWeekCombo.OnChange := WeekComboChanged;
    FWeekCombo.EndUpdate;
  end;
end;

procedure TMainForm.RefreshWorkoutLabels;
var
  Percent: Double;
  Exercise: TExercise;
begin
  if FActiveProfile = nil then
    Exit;

  Exercise := nil;
  if FActiveDay <> nil then
    Exercise := FindExerciseByID(FActiveDay.ExerciseID);
  if Exercise = nil then
    Exercise := FindExerciseByID(FActiveProfile.ExerciseID);

  if Exercise <> nil then
    FExerciseLabel.Text := Exercise.DisplayName
  else if (FActiveDay <> nil) and FActiveDay.IsRestDay then
    FExerciseLabel.Text := 'Pause'
  else if FActiveProfile.ExerciseName <> '' then
    FExerciseLabel.Text := FActiveProfile.ExerciseName
  else
    FExerciseLabel.Text := FActiveProfile.Name;

  if FActiveDay <> nil then
    FMuscleLabel.Text := Format('%s: %s', [FActiveDay.DayName, FActiveDay.MuscleGroup])
  else
    FMuscleLabel.Text := '';

  FInfoLabel.Text := Format('%s  |  %d Wochen (%d Basis + %d Steigerung)',
    [FActiveProfile.Name, FActiveProfile.DurationWeeks, FActiveProfile.BaseWeeks, FActiveProfile.ProgressionWeeks]);
  FSummaryLabel.Text := FActiveProfile.Summary;
  FInfoIntervalValueLabel.Text := FActiveProfile.Summary;
  FInfoTutValueLabel.Text := FormatDuration(FActiveProfile.TotalWorkSeconds);
  FInfoTotalValueLabel.Text := FormatDuration(FActiveProfile.TotalSeconds);
  FPhaseLabel.Text := WorkoutPhaseText(FPhase);

  if FPhase = wpReady then
  begin
    FSetLabel.Text := Format('1 | %d Saetze', [FActiveProfile.SetCount]);
    FCountdownLabel.Text := FActiveProfile.WorkSeconds.ToString;
    FProgress.Value := 0;
    FStartPauseButton.Text := 'WORKOUT STARTEN';
    Exit;
  end;

  if FPhase = wpFinished then
  begin
    FSetLabel.Text := Format('%d | %d Saetze', [FActiveProfile.SetCount, FActiveProfile.SetCount]);
    FCountdownLabel.Text := '00';
    FProgress.Value := 100;
    FStartPauseButton.Text := 'ERNEUT STARTEN';
    Exit;
  end;

  FSetLabel.Text := Format('%d | %d Saetze', [FCurrentSet, FActiveProfile.SetCount]);
  FCountdownLabel.Text := FRemainingSeconds.ToString;

  if FPhaseTotalSeconds <= 0 then
    Percent := 0
  else
    Percent := (1 - (FRemainingSeconds / FPhaseTotalSeconds)) * 100;
  FProgress.Value := EnsureRange(Percent, 0, 100);

  if FRunning then
    FStartPauseButton.Text := 'PAUSE'
  else
    FStartPauseButton.Text := 'FORTSETZEN';
end;

procedure TMainForm.ResetTimerState;
begin
  FTimer.Enabled := False;
  FRunning := False;
  FPhase := wpReady;
  FCurrentSet := 1;
  if FActiveProfile <> nil then
  begin
    FRemainingSeconds := FActiveProfile.WorkSeconds;
    FPhaseTotalSeconds := FActiveProfile.WorkSeconds;
  end
  else
  begin
    FRemainingSeconds := 0;
    FPhaseTotalSeconds := 0;
  end;
  RefreshWorkoutLabels;
end;

procedure TMainForm.RestartClicked(Sender: TObject);
begin
  ResetTimerState;
end;

procedure TMainForm.ResumeWorkout;
begin
  if FPhase in [wpReady, wpFinished] then
    StartWorkout
  else
  begin
    FRunning := True;
    FTimer.Enabled := True;
    RefreshWorkoutLabels;
  end;
end;

function TMainForm.SafeFloat(const Edit: TEdit; const DefaultValue, MinValue, MaxValue: Double): Double;
begin
  if not TryStrToFloat(Edit.Text.Trim, Result) then
    Result := DefaultValue;
  Result := EnsureRange(Result, MinValue, MaxValue);
  Edit.Text := FormatFloat('0.##', Result);
end;

function TMainForm.SafeInt(const Edit: TEdit; const DefaultValue, MinValue, MaxValue: Integer): Integer;
begin
  if not TryStrToInt(Edit.Text.Trim, Result) then
    Result := DefaultValue;
  Result := EnsureRange(Result, MinValue, MaxValue);
  Edit.Text := Result.ToString;
end;

procedure TMainForm.SaveActiveProfile;
var
  Index: Integer;
begin
  if FActiveProfile = nil then
    Exit;

  Index := ActiveProfileIndex;
  ProfileFromInputs(FActiveProfile);
  FStore.SaveProfile(FActiveProfile);
  RebuildTabs;
  FTabControl.TabIndex := Index;
  ResetTimerState;
end;

procedure TMainForm.SaveClicked(Sender: TObject);
begin
  SaveActiveProfile;
end;

procedure TMainForm.SelectProfile(const Profile: TIntervalProfile);
begin
  if Profile = nil then
    Exit;

  FActiveProfile := Profile;
  InputsFromProfile(Profile);
  ResetTimerState;
end;

procedure TMainForm.SelectExercise(const Exercise: TExercise);
var
  Index: Integer;
begin
  if Exercise = nil then
    Exit;

  FActiveExercise := Exercise;
  InputsFromExercise(Exercise);

  Index := FExercises.IndexOf(Exercise);
  if (FExerciseList <> nil) and (Index >= 0) and (Index < FExerciseList.Count) then
    FExerciseList.ItemIndex := Index;
end;

procedure TMainForm.SelectDay(const Day: TTrainingDay);
var
  I: Integer;
  Profile: TIntervalProfile;
begin
  if Day = nil then
    Exit;

  FActiveDay := Day;
  for I := 1 to 7 do
    if FDayButtons[I] <> nil then
      FDayButtons[I].Enabled := (FWeekDays <> nil) and (I <= FWeekDays.Count) and not FWeekDays[I - 1].IsRestDay;

  if (Day.DayIndex >= 1) and (Day.DayIndex <= 7) and (FDayButtons[Day.DayIndex] <> nil) then
    FDayButtons[Day.DayIndex].Enabled := True;

  Profile := FindProfileByID(Day.IntervalProfileID);
  if Profile <> nil then
  begin
    FActiveProfile := Profile;
    InputsFromProfile(Profile);
  end;

  ResetTimerState;
end;

procedure TMainForm.SelectWeek(const Week: TTrainingWeek);
var
  I: Integer;
begin
  if Week = nil then
    Exit;

  FActiveWeek := Week;
  if FWeekCombo <> nil then
    for I := 0 to FWeeks.Count - 1 do
      if FWeeks[I] = Week then
      begin
        FWeekCombo.ItemIndex := I;
        Break;
      end;
  LoadWeekDays(Week);
end;

procedure TMainForm.StartPauseClicked(Sender: TObject);
begin
  if FActiveProfile = nil then
    Exit;

  if FRunning then
    PauseWorkout
  else
    ResumeWorkout;
end;

procedure TMainForm.StartWorkout;
begin
  SaveActiveProfile;
  FPhase := wpWork;
  FCurrentSet := 1;
  FRemainingSeconds := FActiveProfile.WorkSeconds;
  FPhaseTotalSeconds := FActiveProfile.WorkSeconds;
  FRunning := True;
  FTimer.Enabled := True;
  RefreshWorkoutLabels;
end;

procedure TMainForm.TabChanged(Sender: TObject);
begin
  if (FTabControl.TabIndex >= 0) and (FTabControl.TabIndex < FProfiles.Count) then
    SelectProfile(FProfiles[FTabControl.TabIndex]);
end;

procedure TMainForm.TimerTick(Sender: TObject);
begin
  if not FRunning then
    Exit;

  Dec(FRemainingSeconds);
  if FRemainingSeconds <= 0 then
    NextPhase
  else
    RefreshWorkoutLabels;
end;

end.
