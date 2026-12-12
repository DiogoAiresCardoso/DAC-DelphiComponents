object Form1: TForm1
  Left = 0
  Top = 0
  Caption = 'DAC   '#8226'   Galeria de componentes'
  ClientHeight = 764
  ClientWidth = 1190
  Constraints.MinHeight = 540
  Constraints.MinWidth = 820
  Position = poScreenCenter
  Scaled = False
  OnCreate = FormCreate
  PixelsPerInch = 96
  TextHeight = 15
  object TopBar: TDACContainer
    Left = 0
    Top = 0
    Width = 1190
    Height = 72
    ShowHeader = False
    ContentPadding = 0
    CornerRadius = 0
    Align = alTop
    BorderWidth = 0
    object Brand: TDACSystemText
      Left = 24
      Top = 14
      Width = 114
      Height = 42
      Role = mtrDisplay
      Tone = mttSuccess
      Bold = True
      Text = 'DAC'
    end
    object BrandTitle: TDACSystemText
      Left = 202
      Top = 13
      Width = 500
      Height = 25
      Role = mtrBody
      Tone = mttPrimary
      Bold = True
      Text = 'Galeria de componentes'
    end
    object BrandDetail: TDACSystemText
      Left = 202
      Top = 36
      Width = 475
      Height = 24
      Role = mtrSmall
      Tone = mttSecondary
      Bold = False
      Text = 'Delphi VCL   /   Skia'
    end
    object ThemeButton: TDACButton
      Left = 992
      Top = 17
      Width = 172
      Height = 38
      Caption = 'Tema escuro'
      Kind = mbkSecondary
      OnClick = ThemeClick
      Anchors = [akTop, akRight]
    end
  end
  object StatusBar: TDACStatusBar
    Left = 0
    Top = 730
    Width = 1190
    Height = 34
    Align = alBottom
    LeftText = 'Galeria pronta'
    RightText = '32 componentes   /   Win32'
  end
  object GalleryTabs: TDACTabs
    Left = 0
    Top = 72
    Width = 1190
    Height = 658
    Align = alClient
    ActivePage = tsOverview
    ActiveIndex = 0
    Orientation = mtoVertical
    Appearance = mtaPills
    TabWidth = 184
    TabHeight = 42
    ShowContentBorder = False
    OnChange = PageChanged
    object tsOverview: TTabSheet
      Caption = 'Vis'#227'o geral'
      object viewOverview: TDACScrollContainer
        Left = 0
        Top = 0
        Width = 978
        Height = 646
        Align = alClient
        AutoScroll = True
        BorderStyle = bsNone
        Appearance = mscaViewport
        ScrollBarMode = msbmAuto
        object headingOverview: TDACSystemText
          Left = 32
          Top = 20
          Width = 845
          Height = 40
          Role = mtrDisplay
          Tone = mttPrimary
          Bold = True
          Text = 'Pedidos da loja'
        end
        object subtitleOverview: TDACSystemText
          Left = 32
          Top = 63
          Width = 856
          Height = 24
          Role = mtrSmall
          Tone = mttSecondary
          Bold = False
          Text = 'Um exemplo de painel constru'#237'do com os componentes da paleta DAC.'
        end
        object OpenOrders: TDACButton
          Left = 718
          Top = 33
          Width = 185
          Height = 38
          Caption = 'Ver pedidos'
          Kind = mbkPrimary
          ShowIcon = True
          IconKind = mikArrowRight
          OnClick = OpenOrdersClick
          IconPosition = mipRight
        end
        object OverviewCards: TDACGridContainer
          Left = 32
          Top = 108
          Width = 872
          Height = 114
          Appearance = mgcaTransparent
          Columns = 3
          ContentPadding = 0
          RowHeight = 112
          Gutter = 16
          object OrderCount: TDACSummaryCard
            Left = 0
            Top = 0
            Width = 262
            Height = 112
            Appearance = mcsaDashboard
            Title = 'Pedidos em agosto'
            Value = '82'
            FooterText = '24 a mais que em julho'
            IconKind = mikInventoryStack
          end
          object Revenue: TDACSummaryCard
            Left = 296
            Top = 0
            Width = 262
            Height = 112
            Appearance = mcsaDashboard
            Title = 'Faturamento'
            Value = 'R$ 28.464,50'
            FooterText = 'Total do m'#234's'
            IconKind = mikChartLine
          end
          object Ticket: TDACSummaryCard
            Left = 592
            Top = 0
            Width = 262
            Height = 112
            Appearance = mcsaDashboard
            Title = 'Ticket m'#233'dio'
            Value = 'R$ 347,13'
            FooterText = 'Por pedido'
            IconKind = mikChartBar
          end
        end
        object OverviewChart: TDACContainer
          Left = 32
          Top = 244
          Width = 548
          Height = 314
          ShowHeader = False
          ContentPadding = 0
          CornerRadius = 12
          object OrdersLabel: TDACSystemText
            Left = 24
            Top = 16
            Width = 590
            Height = 24
            Role = mtrBody
            Tone = mttPrimary
            Bold = True
            Text = 'Pedidos e meta mensal'
          end
          object OrdersNote: TDACSystemText
            Left = 24
            Top = 43
            Width = 430
            Height = 24
            Role = mtrSmall
            Tone = mttSecondary
            Bold = False
            Text = 'Janeiro a agosto   /   Quantidade de pedidos'
          end
          object OverviewSeries: TDACChart
            Left = 18
            Top = 77
            Width = 512
            Height = 216
            Options.JSON =
              '{"animation":false,"color":["#2F9E22","#74D64A","#197661","#E0B846"],"grid":{"left":42,"right":22,"top":22,"bo' +
              'ttom":32},"xAxis":{"type":"category","data":["Jan","Fev","Mar","Abr","Mai","Jun","Jul","Ago"]},"yAxis":{"type"' +
              ':"value"},"series":[{"type":"bar","name":"Pedidos","data":[26,42,31,54,47,69,58,82],"itemStyle":{"borderRadius' +
              '":5}},{"type":"line","name":"Meta","data":[35,38,41,45,50,54,60,68],"smooth":true}]}'
          end
        end
        object OverviewSummary: TDACContainer
          Left = 598
          Top = 244
          Width = 306
          Height = 314
          ShowHeader = False
          ContentPadding = 0
          CornerRadius = 12
          object DeliveryTitle: TDACSystemText
            Left = 22
            Top = 16
            Width = 266
            Height = 24
            Role = mtrBody
            Tone = mttPrimary
            Bold = True
            Text = 'Entregas de agosto'
          end
          object DeliveryChart: TDACChart
            Left = 61
            Top = 43
            Width = 184
            Height = 151
            Options.JSON =
              '{"animation":false,"color":["#2F9E22","#74D64A","#197661","#E0B846"],"series":[{"type":"pie","name":"Pedidos",' +
              '"radius":["52%","78%"],"label":{"show":false},"data":[{"name":"Entregues","value":68},{"name":"Em rota","value' +
              '":20},{"name":"Pendentes","value":12}]}]}'
          end
          object DeliveredBadge: TDACBadge
            Left = 22
            Top = 192
            Width = 128
            Height = 30
            Caption = 'Entregues'
            Kind = mbkPill
            Status = mbsSuccess
            Appearance = mbaFilled
          end
          object RouteBadge: TDACBadge
            Left = 22
            Top = 231
            Width = 128
            Height = 30
            Caption = 'Em rota'
            Kind = mbkPill
            Status = mbsWarning
            Appearance = mbaFilled
          end
          object PendingBadge: TDACBadge
            Left = 22
            Top = 270
            Width = 128
            Height = 30
            Caption = 'Pendentes'
            Kind = mbkPill
            Status = mbsDanger
            Appearance = mbaFilled
          end
          object Percent0: TDACSystemText
            Left = 222
            Top = 195
            Width = 64
            Height = 24
            Role = mtrBody
            Tone = mttPrimary
            Bold = True
            Text = '68%'
          end
          object Percent1: TDACSystemText
            Left = 222
            Top = 234
            Width = 64
            Height = 24
            Role = mtrBody
            Tone = mttPrimary
            Bold = True
            Text = '20%'
          end
          object Percent2: TDACSystemText
            Left = 222
            Top = 273
            Width = 64
            Height = 24
            Role = mtrBody
            Tone = mttPrimary
            Bold = True
            Text = '12%'
          end
        end
      end
    end
    object tsButtons: TTabSheet
      Caption = 'Bot'#245'es'
      object viewButtons: TDACScrollContainer
        Left = 0
        Top = 0
        Width = 978
        Height = 646
        Align = alClient
        AutoScroll = True
        BorderStyle = bsNone
        Appearance = mscaViewport
        ScrollBarMode = msbmAuto
        object headingButtons: TDACSystemText
          Left = 32
          Top = 20
          Width = 845
          Height = 40
          Role = mtrDisplay
          Tone = mttPrimary
          Bold = True
          Text = 'Bot'#245'es e a'#231#245'es'
        end
        object subtitleButtons: TDACSystemText
          Left = 32
          Top = 63
          Width = 856
          Height = 24
          Role = mtrSmall
          Tone = mttSecondary
          Bold = False
          Text = 'TDACButton   /   Clique em uma variante para ver a a'#231#227'o na barra inferior.'
        end
        object ButtonVariants: TDACContainer
          Left = 32
          Top = 106
          Width = 872
          Height = 188
          ShowHeader = False
          ContentPadding = 0
          CornerRadius = 12
          object VariantHeading: TDACSystemText
            Left = 24
            Top = 16
            Width = 590
            Height = 24
            Role = mtrBody
            Tone = mttPrimary
            Bold = True
            Text = 'Hierarquia de a'#231#245'es'
          end
          object btnKindPrimary: TDACButton
            Left = 24
            Top = 64
            Width = 156
            Height = 38
            Caption = 'Salvar'
            Kind = mbkPrimary
            ShowIcon = True
            IconKind = mikCheck
            OnClick = ActionClick
          end
          object btnKindSecondary: TDACButton
            Left = 190
            Top = 64
            Width = 156
            Height = 38
            Caption = 'Editar'
            Kind = mbkSecondary
            ShowIcon = True
            IconKind = mikEdit
            OnClick = ActionClick
          end
          object btnKindGhost: TDACButton
            Left = 356
            Top = 64
            Width = 156
            Height = 38
            Caption = 'Cancelar'
            Kind = mbkGhost
            ShowIcon = True
            IconKind = mikClose
            OnClick = ActionClick
          end
          object btnKindWarning: TDACButton
            Left = 522
            Top = 64
            Width = 156
            Height = 38
            Caption = 'Revisar'
            Kind = mbkWarning
            ShowIcon = True
            IconKind = mikWarning
            OnClick = ActionClick
          end
          object btnKindDanger: TDACButton
            Left = 688
            Top = 64
            Width = 156
            Height = 38
            Caption = 'Excluir'
            Kind = mbkDanger
            ShowIcon = True
            IconKind = mikTrash
            OnClick = ActionClick
          end
          object btnKindTransparent: TDACButton
            Left = 24
            Top = 124
            Width = 156
            Height = 38
            Caption = 'Mais op'#231#245'es'
            Kind = mbkTransparent
            ShowIcon = True
            IconKind = mikMoreHorizontal
            OnClick = ActionClick
          end
          object btnLoading: TDACButton
            Left = 190
            Top = 124
            Width = 156
            Height = 38
            Caption = 'Salvando'
            Kind = mbkPrimary
            OnClick = ActionClick
            Loading = True
          end
          object btnDisabled: TDACButton
            Left = 356
            Top = 124
            Width = 156
            Height = 38
            Caption = 'Indispon'#237'vel'
            Kind = mbkSecondary
            OnClick = ActionClick
            Enabled = False
          end
        end
        object ButtonIcons: TDACContainer
          Left = 32
          Top = 312
          Width = 872
          Height = 210
          ShowHeader = False
          ContentPadding = 0
          CornerRadius = 12
          object IconHeading: TDACSystemText
            Left = 24
            Top = 16
            Width = 590
            Height = 24
            Role = mtrBody
            Tone = mttPrimary
            Bold = True
            Text = #205'cones e tamanhos'
          end
          object IconAdd: TDACButton
            Left = 24
            Top = 59
            Width = 47
            Height = 38
            Caption = ''
            Kind = mbkSecondary
            ShowIcon = True
            IconKind = mikAdd
            OnClick = ActionClick
            ShowHint = True
            Hint = 'Adicionar'
          end
          object IconSearch: TDACButton
            Left = 82
            Top = 59
            Width = 47
            Height = 38
            Caption = ''
            Kind = mbkSecondary
            ShowIcon = True
            IconKind = mikSearch
            OnClick = ActionClick
            ShowHint = True
            Hint = 'Pesquisar'
          end
          object IconCopy: TDACButton
            Left = 140
            Top = 59
            Width = 47
            Height = 38
            Caption = ''
            Kind = mbkSecondary
            ShowIcon = True
            IconKind = mikCopy
            OnClick = ActionClick
            ShowHint = True
            Hint = 'Copiar'
          end
          object IconSave: TDACButton
            Left = 198
            Top = 59
            Width = 47
            Height = 38
            Caption = ''
            Kind = mbkSecondary
            ShowIcon = True
            IconKind = mikSave
            OnClick = ActionClick
            ShowHint = True
            Hint = 'Salvar'
          end
          object IconFilter: TDACButton
            Left = 256
            Top = 59
            Width = 47
            Height = 38
            Caption = ''
            Kind = mbkSecondary
            ShowIcon = True
            IconKind = mikFilter
            OnClick = ActionClick
            ShowHint = True
            Hint = 'Filtrar'
          end
          object IconRefresh: TDACButton
            Left = 314
            Top = 59
            Width = 47
            Height = 38
            Caption = ''
            Kind = mbkSecondary
            ShowIcon = True
            IconKind = mikRefresh
            OnClick = ActionClick
            ShowHint = True
            Hint = 'Atualizar'
          end
          object IconDownload: TDACButton
            Left = 372
            Top = 59
            Width = 47
            Height = 38
            Caption = ''
            Kind = mbkSecondary
            ShowIcon = True
            IconKind = mikDownload
            OnClick = ActionClick
            ShowHint = True
            Hint = 'Baixar'
          end
          object IconUpload: TDACButton
            Left = 430
            Top = 59
            Width = 47
            Height = 38
            Caption = ''
            Kind = mbkSecondary
            ShowIcon = True
            IconKind = mikUpload
            OnClick = ActionClick
            ShowHint = True
            Hint = 'Enviar'
          end
          object IconPrint: TDACButton
            Left = 488
            Top = 59
            Width = 47
            Height = 38
            Caption = ''
            Kind = mbkSecondary
            ShowIcon = True
            IconKind = mikPrint
            OnClick = ActionClick
            ShowHint = True
            Hint = 'Imprimir'
          end
          object IconMoreVertical: TDACButton
            Left = 546
            Top = 59
            Width = 47
            Height = 38
            Caption = ''
            Kind = mbkSecondary
            ShowIcon = True
            IconKind = mikMoreVertical
            OnClick = ActionClick
            ShowHint = True
            Hint = 'Mais'
          end
          object sizeSmall: TDACButton
            Left = 24
            Top = 135
            Width = 152
            Height = 38
            Caption = 'Pequeno'
            Kind = mbkPrimary
            OnClick = ActionClick
            Size = mbsSmall
          end
          object sizeMedium: TDACButton
            Left = 194
            Top = 135
            Width = 152
            Height = 38
            Caption = 'M'#233'dio'
            Kind = mbkPrimary
            OnClick = ActionClick
            Size = mbsMedium
          end
          object sizeLarge: TDACButton
            Left = 364
            Top = 135
            Width = 152
            Height = 38
            Caption = 'Grande'
            Kind = mbkPrimary
            OnClick = ActionClick
            Size = mbsLarge
          end
          object SplitMain: TDACButton
            Left = 580
            Top = 135
            Width = 180
            Height = 38
            Caption = 'Novo pedido'
            Kind = mbkSecondary
            ShowIcon = True
            IconKind = mikAdd
            OnClick = ActionClick
          end
          object SplitMenu: TDACButton
            Left = 765
            Top = 135
            Width = 46
            Height = 38
            Caption = ''
            Kind = mbkSecondary
            ShowIcon = True
            IconKind = mikChevronDown
            OnClick = ActionClick
            Hint = 'Outras a'#231#245'es'
          end
        end
      end
    end
    object tsInputs: TTabSheet
      Caption = 'Campos'
      object viewInputs: TDACScrollContainer
        Left = 0
        Top = 0
        Width = 978
        Height = 646
        Align = alClient
        AutoScroll = True
        BorderStyle = bsNone
        Appearance = mscaViewport
        ScrollBarMode = msbmAuto
        object headingInputs: TDACSystemText
          Left = 32
          Top = 20
          Width = 845
          Height = 40
          Role = mtrDisplay
          Tone = mttPrimary
          Bold = True
          Text = 'Campos de entrada'
        end
        object subtitleInputs: TDACSystemText
          Left = 32
          Top = 63
          Width = 856
          Height = 24
          Role = mtrSmall
          Tone = mttSecondary
          Bold = False
          Text = 'TDACEdit, TDACButtonEdit, TDACNumericEdit e TDACMemo'
        end
        object InputPanel: TDACContainer
          Left = 32
          Top = 106
          Width = 872
          Height = 465
          ShowHeader = False
          ContentPadding = 0
          CornerRadius = 12
          object EditHeading: TDACSystemText
            Left = 24
            Top = 16
            Width = 590
            Height = 24
            Role = mtrBody
            Tone = mttPrimary
            Bold = True
            Text = 'Dados do cliente'
          end
          object Customer: TDACEdit
            Left = 24
            Top = 59
            Width = 258
            Height = 66
            LabelText = 'Nome completo'
            Text = 'Ana Martins'
            Required = True
          end
          object CustomerDoc: TDACEdit
            Left = 306
            Top = 59
            Width = 258
            Height = 66
            LabelText = 'CPF'
            EditKind = mekMasked
            EditMask = '000.000.000\-00;1;_'
          end
          object Password: TDACEdit
            Left = 588
            Top = 59
            Width = 258
            Height = 66
            LabelText = 'Senha'
            EditKind = mekPassword
            Text = 'Exemplo'
          end
          object CustomerSearch: TDACEdit
            Left = 24
            Top = 151
            Width = 258
            Height = 66
            LabelText = 'Buscar cliente'
            EditKind = mekSearch
            Placeholder = 'Nome ou documento'
          end
          object CustomerEmail: TDACEdit
            Left = 306
            Top = 151
            Width = 258
            Height = 70
            LabelText = 'E-mail'
            Text = 'ana@'
            Status = mesDanger
            ErrorText = 'Informe um e-mail v'#225'lido'
          end
          object CustomerCode: TDACButtonEdit
            Left = 588
            Top = 151
            Width = 258
            Height = 66
            LabelText = 'C'#243'digo'
            ButtonIconKind = mikSearch
            OnButtonClick = LookupClick
          end
          object Price: TDACNumericEdit
            Left = 24
            Top = 248
            Width = 258
            Height = 66
            LabelText = 'Pre'#231'o unit'#225'rio'
            NumericKind = dnkCurrency
            Value = 349.270000
          end
          object Weight: TDACNumericEdit
            Left = 306
            Top = 248
            Width = 258
            Height = 66
            LabelText = 'Peso'
            NumericKind = dnkWeight
            SuffixText = 'kg'
            Value = 25.375000
          end
          object Locked: TDACEdit
            Left = 588
            Top = 248
            Width = 258
            Height = 66
            LabelText = 'Somente leitura'
            Text = 'Cadastro confirmado'
            ReadOnly = True
            Status = mesSuccess
          end
          object Notes: TDACMemo
            Left = 24
            Top = 331
            Width = 822
            Height = 108
            LabelText = 'Observa'#231#245'es'
            Text = 'Entrega preferencial no per'#237'odo da manh'#227'.'
          end
        end
      end
    end
    object tsSelections: TTabSheet
      Caption = 'Datas e sele'#231#227'o'
      object viewSelections: TDACScrollContainer
        Left = 0
        Top = 0
        Width = 978
        Height = 646
        Align = alClient
        AutoScroll = True
        BorderStyle = bsNone
        Appearance = mscaViewport
        ScrollBarMode = msbmAuto
        object headingSelections: TDACSystemText
          Left = 32
          Top = 20
          Width = 845
          Height = 40
          Role = mtrDisplay
          Tone = mttPrimary
          Bold = True
          Text = 'Datas e sele'#231#227'o'
        end
        object subtitleSelections: TDACSystemText
          Left = 32
          Top = 63
          Width = 856
          Height = 24
          Role = mtrSmall
          Tone = mttSecondary
          Bold = False
          Text = 'Selecione um intervalo e experimente as op'#231#245'es com o teclado.'
        end
        object RangePanel: TDACContainer
          Left = 32
          Top = 106
          Width = 872
          Height = 157
          ShowHeader = False
          ContentPadding = 0
          CornerRadius = 12
          object PeriodHeading: TDACSystemText
            Left = 24
            Top = 16
            Width = 590
            Height = 24
            Role = mtrBody
            Tone = mttPrimary
            Bold = True
            Text = 'Per'#237'odo de entrega'
          end
          object demoPeriodStart: TDACDateTimePicker
            Left = 24
            Top = 62
            Width = 211
            Height = 66
            LabelText = 'De'
          end
          object demoPeriodEnd: TDACDateTimePicker
            Left = 253
            Top = 62
            Width = 211
            Height = 66
            LabelText = 'At'#233
          end
          object demoQuickPeriod: TDACQuickPeriodPicker
            Left = 480
            Top = 82
            Width = 144
            Height = 30
            StartDatePicker = demoPeriodStart
            EndDatePicker = demoPeriodEnd
          end
          object DeliveryTime: TDACDateTimePicker
            Left = 646
            Top = 62
            Width = 200
            Height = 66
            LabelText = 'Hor'#225'rio'
            PickerKind = dtkTime
            DateTime = 0.62500000
          end
        end
        object SelectionsPanel: TDACContainer
          Left = 32
          Top = 281
          Width = 872
          Height = 240
          ShowHeader = False
          ContentPadding = 0
          CornerRadius = 12
          object OptionsHeading: TDACSystemText
            Left = 24
            Top = 16
            Width = 590
            Height = 24
            Role = mtrBody
            Tone = mttPrimary
            Bold = True
            Text = 'Prefer'#234'ncias do pedido'
          end
          object Delivery: TDACComboBox
            Left = 24
            Top = 61
            Width = 258
            Height = 66
            LabelText = 'Modalidade'
            Items.Strings = (
              'Normal'
              'Expressa'
              'Retirada')
            ItemIndex = 0
          end
          object demoCheck: TDACCheckBox
            Left = 316
            Top = 83
            Width = 218
            Height = 32
            Caption = 'Enviar por e-mail'
          end
          object demoRadio: TDACRadioButton
            Left = 586
            Top = 83
            Width = 224
            Height = 32
            Caption = 'Endere'#231'o principal'
          end
          object demoToggle: TDACToggleSwitch
            Left = 24
            Top = 164
            Width = 258
            Height = 32
            Caption = 'Avisar na entrega'
            Checked = True
          end
          object DiscountLabel: TDACSystemText
            Left = 314
            Top = 145
            Width = 380
            Height = 24
            Role = mtrSmall
            Tone = mttSecondary
            Bold = False
            Text = 'Desconto aplicado'
          end
          object demoSlider: TDACSlider
            Left = 314
            Top = 172
            Width = 508
            Height = 36
            Position = 20
            ShowValue = True
            OnChange = SliderChange
          end
        end
      end
    end
    object tsLayout: TTabSheet
      Caption = 'Cont'#234'ineres e abas'
      object viewLayout: TDACScrollContainer
        Left = 0
        Top = 0
        Width = 978
        Height = 646
        Align = alClient
        AutoScroll = True
        BorderStyle = bsNone
        Appearance = mscaViewport
        ScrollBarMode = msbmAuto
        object headingLayout: TDACSystemText
          Left = 32
          Top = 20
          Width = 845
          Height = 40
          Role = mtrDisplay
          Tone = mttPrimary
          Bold = True
          Text = 'Composi'#231#227'o de telas'
        end
        object subtitleLayout: TDACSystemText
          Left = 32
          Top = 63
          Width = 856
          Height = 24
          Role = mtrSmall
          Tone = mttSecondary
          Bold = False
          Text = 'TDACContainer, TDACGridContainer, TDACScrollContainer e TDACTabs'
        end
        object SectionExample: TDACContainer
          Left = 32
          Top = 104
          Width = 872
          Height = 190
          ShowHeader = True
          ContentPadding = 20
          CornerRadius = 12
          Title = 'Dados da empresa'
          Subtitle = 'Agrupamento com cabe'#231'alho'
          ShowHeaderBackground = True
          SectionNumber = 1
          object OrgName: TDACEdit
            Left = 24
            Top = 94
            Width = 372
            Height = 64
            LabelText = 'Empresa'
            Text = 'Loja Central'
          end
          object OrgCity: TDACEdit
            Left = 423
            Top = 94
            Width = 412
            Height = 64
            LabelText = 'Cidade'
            Text = 'S'#227'o Paulo'
          end
        end
        object ExampleTabs: TDACTabs
          Left = 32
          Top = 316
          Width = 872
          Height = 210
          ActivePage = tabProfile
          ActiveIndex = 0
          Appearance = mtaSegmented
          object tabProfile: TTabSheet
            Caption = 'Perfil'
            object ExampleProfile: TDACEdit
              Left = 24
              Top = 32
              Width = 520
              Height = 64
              LabelText = 'Nome da conta'
              Text = 'Conta de demonstra'#231#227'o'
            end
          end
          object tabAccess: TTabSheet
            Caption = 'Permiss'#245'es'
            object ExampleAccess: TDACEdit
              Left = 24
              Top = 32
              Width = 520
              Height = 64
              LabelText = 'Perfil de acesso'
              Text = 'Perfil de administrador'
              ReadOnly = True
            end
          end
          object tabActivity: TTabSheet
            Caption = 'Hist'#243'rico'
            object ExampleActivity: TDACEdit
              Left = 24
              Top = 32
              Width = 520
              Height = 64
              LabelText = 'Atividade recente'
              Text = 'Nenhuma mudan'#231'a recente'
              ReadOnly = True
            end
          end
        end
      end
    end
    object tsIndicators: TTabSheet
      Caption = 'Indicadores'
      object viewIndicators: TDACScrollContainer
        Left = 0
        Top = 0
        Width = 978
        Height = 646
        Align = alClient
        AutoScroll = True
        BorderStyle = bsNone
        Appearance = mscaViewport
        ScrollBarMode = msbmAuto
        object headingIndicators: TDACSystemText
          Left = 32
          Top = 20
          Width = 845
          Height = 40
          Role = mtrDisplay
          Tone = mttPrimary
          Bold = True
          Text = 'Indicadores e estados'
        end
        object subtitleIndicators: TDACSystemText
          Left = 32
          Top = 63
          Width = 856
          Height = 24
          Role = mtrSmall
          Tone = mttSecondary
          Bold = False
          Text = 'Arraste o controle deslizante para ajustar os dois indicadores de progresso.'
        end
        object ProgressPanel: TDACContainer
          Left = 32
          Top = 106
          Width = 872
          Height = 196
          ShowHeader = False
          ContentPadding = 0
          CornerRadius = 12
          object ProgressHeading: TDACSystemText
            Left = 24
            Top = 16
            Width = 590
            Height = 24
            Role = mtrBody
            Tone = mttPrimary
            Bold = True
            Text = 'Progresso'
          end
          object progressSlider: TDACSlider
            Left = 24
            Top = 62
            Width = 500
            Height = 36
            Position = 65
            ShowValue = True
            OnChange = SliderChange
          end
          object demoProgress: TDACProgress
            Left = 24
            Top = 121
            Width = 500
            Height = 40
            Value = 65
          end
          object demoCircularProgress: TDACProgress
            Left = 651
            Top = 30
            Width = 132
            Height = 132
            Kind = mpkCircular
            Value = 65
          end
        end
        object Chips: TDACContainer
          Left = 32
          Top = 320
          Width = 872
          Height = 100
          ShowHeader = False
          ContentPadding = 0
          CornerRadius = 12
          object ChipHeading: TDACSystemText
            Left = 24
            Top = 16
            Width = 590
            Height = 24
            Role = mtrBody
            Tone = mttPrimary
            Bold = True
            Text = 'Situa'#231#245'es'
          end
          object Badge0: TDACBadge
            Left = 24
            Top = 53
            Width = 158
            Height = 30
            Caption = 'Conclu'#237'do'
            Kind = mbkChip
            Status = mbsSuccess
            Appearance = mbaFilled
          end
          object Badge1: TDACBadge
            Left = 192
            Top = 53
            Width = 158
            Height = 30
            Caption = 'Aguardando'
            Kind = mbkPill
            Status = mbsWarning
            Appearance = mbaFilled
          end
          object Badge2: TDACBadge
            Left = 360
            Top = 53
            Width = 158
            Height = 30
            Caption = 'Cancelado'
            Kind = mbkTag
            Status = mbsDanger
            Appearance = mbaFilled
          end
          object Badge3: TDACBadge
            Left = 528
            Top = 53
            Width = 158
            Height = 30
            Caption = 'Selecionado'
            Kind = mbkBadge
            Status = mbsSuccess
            ShowClose = True
            OnCloseClick = BadgeClose
          end
          object RestoreBadge: TDACButton
            Left = 722
            Top = 48
            Width = 126
            Height = 38
            Caption = 'Restaurar'
            Kind = mbkGhost
            OnClick = RestoreClick
          end
        end
        object LoadingPanel: TDACContainer
          Left = 32
          Top = 438
          Width = 872
          Height = 130
          ShowHeader = False
          ContentPadding = 0
          CornerRadius = 12
          object LoadingHeading: TDACSystemText
            Left = 24
            Top = 16
            Width = 590
            Height = 24
            Role = mtrBody
            Tone = mttPrimary
            Bold = True
            Text = 'Carregamento'
          end
          object LoadingSpinner: TDACLoading
            Left = 24
            Top = 56
            Width = 196
            Height = 52
            Active = True
            Kind = mlkSpinner
          end
          object LoadingDots: TDACLoading
            Left = 235
            Top = 56
            Width = 196
            Height = 52
            Active = True
            Kind = mlkDots
          end
          object LoadingSkeleton: TDACLoading
            Left = 446
            Top = 56
            Width = 196
            Height = 52
            Active = True
            Kind = mlkSkeleton
          end
          object Animate: TDACToggleSwitch
            Left = 663
            Top = 65
            Width = 190
            Height = 32
            Caption = 'Animar'
            Checked = True
            OnChange = AnimationChange
          end
        end
      end
    end
    object tsFeedback: TTabSheet
      Caption = 'Mensagens'
      object viewFeedback: TDACScrollContainer
        Left = 0
        Top = 0
        Width = 978
        Height = 646
        Align = alClient
        AutoScroll = True
        BorderStyle = bsNone
        Appearance = mscaViewport
        ScrollBarMode = msbmAuto
        object headingFeedback: TDACSystemText
          Left = 32
          Top = 20
          Width = 845
          Height = 40
          Role = mtrDisplay
          Tone = mttPrimary
          Bold = True
          Text = 'Mensagens e sobreposi'#231#227'o'
        end
        object subtitleFeedback: TDACSystemText
          Left = 32
          Top = 63
          Width = 856
          Height = 24
          Role = mtrSmall
          Tone = mttSecondary
          Bold = False
          Text = 'TDACToast, TDACModalDialog, TDACTooltip e TDACBackdrop'
        end
        object Messages: TDACContainer
          Left = 32
          Top = 106
          Width = 872
          Height = 342
          ShowHeader = False
          ContentPadding = 0
          CornerRadius = 12
          object MessagesHeading: TDACSystemText
            Left = 24
            Top = 16
            Width = 590
            Height = 24
            Role = mtrBody
            Tone = mttPrimary
            Bold = True
            Text = 'Retorno ao usu'#225'rio'
          end
          object demoToast: TDACToast
            Left = 24
            Top = 69
            Width = 384
            Height = 84
            TitleText = 'Pedido atualizado'
            MessageText = 'Os dados foram salvos com sucesso.'
          end
          object demoModal: TDACModalDialog
            Left = 436
            Top = 69
            Width = 410
            Height = 138
            Status = mssInfo
            TitleText = 'Confirma'#231#227'o'
            MessageText = 'Deseja enviar o pedido para separa'#231#227'o?'
          end
          object TipTarget: TDACButton
            Left = 24
            Top = 185
            Width = 194
            Height = 38
            Caption = 'Passe o mouse'
            Kind = mbkSecondary
            ShowIcon = True
            IconKind = mikEye
            OnClick = TipClick
          end
          object demoTooltip: TDACTooltip
            Left = 24
            Top = 237
            Width = 342
            Height = 40
            TargetControl = TipTarget
            Text = 'Voc'#234' pode revisar os dados antes de enviar.'
            Visible = False
          end
          object OpenModal: TDACButton
            Left = 436
            Top = 238
            Width = 240
            Height = 38
            Caption = 'Abrir confirma'#231#227'o'
            Kind = mbkPrimary
            ShowIcon = True
            IconKind = mikCheck
            OnClick = BackdropClick
          end
        end
      end
    end
    object tsOrders: TTabSheet
      Caption = 'Grade de dados'
      object viewOrders: TDACScrollContainer
        Left = 0
        Top = 0
        Width = 978
        Height = 646
        Align = alClient
        AutoScroll = True
        BorderStyle = bsNone
        Appearance = mscaViewport
        ScrollBarMode = msbmAuto
        object headingOrders: TDACSystemText
          Left = 32
          Top = 20
          Width = 845
          Height = 40
          Role = mtrDisplay
          Tone = mttPrimary
          Bold = True
          Text = 'Pedidos'
        end
        object subtitleOrders: TDACSystemText
          Left = 32
          Top = 63
          Width = 856
          Height = 24
          Role = mtrSmall
          Tone = mttSecondary
          Bold = False
          Text = 'TDACDBGrid e TDACPagination   /   Dados de exemplo em mem'#243'ria.'
        end
        object demoDBGrid: TDACDBGrid
          Left = 32
          Top = 109
          Width = 872
          Height = 356
          DataSource = OrdersSource
          ActionKeyFields = 'ID'
          OnActionExecute = OrderAction
          Columns = <
            item
              FieldName = 'ID'
              Title.Caption = 'Pedido'
              Width = 106
            end
            item
              FieldName = 'NOME'
              Title.Caption = 'Cliente'
              Width = 209
            end
            item
              FieldName = 'CIDADE'
              Title.Caption = 'Cidade'
              Width = 169
            end
            item
              FieldName = 'TOTAL'
              Title.Caption = 'Valor (R$)'
              Width = 129
            end
            item
              FieldName = 'SITUACAO'
              BadgeMode = dbmRules
              BadgeRules = <
                item
                  Value = 'Entregue'
                  Status = mbsSuccess
                  Appearance = mbaFilled
                end
                item
                  Value = 'Em rota'
                  Status = mbsWarning
                  Appearance = mbaFilled
                end
                item
                  Value = 'Pendente'
                  Status = mbsDanger
                  Appearance = mbaFilled
                end>
              Title.Caption = 'Situa'#231#227'o'
              Width = 129
            end
            item
              LayoutKey = 'acoes'
              Title.Caption = 'Detalhes'
              Width = 102
              Sortable = False
              Actions = <
                item
                  ActionId = 'ver'
                  Caption = 'Ver'
                  Width = 76
                  IconKind = mikEye
                end>
            end>
        end
        object demoPagination: TDACPagination
          Left = 32
          Top = 487
          Width = 872
          Height = 50
          PageCount = 9
          PageIndex = 1
          PageSize = 10
          OnChange = PageSizeChanged
        end
      end
    end
    object tsTrees: TTabSheet
      Caption = #193'rvores'
      object viewTrees: TDACScrollContainer
        Left = 0
        Top = 0
        Width = 978
        Height = 646
        Align = alClient
        AutoScroll = True
        BorderStyle = bsNone
        Appearance = mscaViewport
        ScrollBarMode = msbmAuto
        object headingTrees: TDACSystemText
          Left = 32
          Top = 20
          Width = 845
          Height = 40
          Role = mtrDisplay
          Tone = mttPrimary
          Bold = True
          Text = 'Estruturas hier'#225'rquicas'
        end
        object subtitleTrees: TDACSystemText
          Left = 32
          Top = 63
          Width = 856
          Height = 24
          Role = mtrSmall
          Tone = mttSecondary
          Bold = False
          Text = 'Compare os itens da cole'#231#227'o com os registros vinculados a um conjunto de dados.'
        end
        object ManualHeading: TDACSystemText
          Left = 32
          Top = 110
          Width = 402
          Height = 24
          Role = mtrBody
          Tone = mttPrimary
          Bold = True
          Text = 'TDACTreeView'
        end
        object DataHeading: TDACSystemText
          Left = 476
          Top = 110
          Width = 402
          Height = 24
          Role = mtrBody
          Tone = mttPrimary
          Bold = True
          Text = 'TDACDBTreeView'
        end
        object ManualTree: TDACTreeView
          Left = 32
          Top = 150
          Width = 426
          Height = 332
          ShowCheckBoxes = True
          Columns = <
            item
              Caption = 'Categorias'
              Width = 405
            end>
        end
        object BoundTree: TDACDBTreeView
          Left = 476
          Top = 150
          Width = 428
          Height = 332
          DataSource = GroupsSource
          KeyField = 'ID'
          ParentField = 'PAI'
          Columns = <
            item
              FieldName = 'NOME'
              Caption = 'Categorias vinculadas'
              Width = 404
            end>
        end
        object ExpandTree: TDACButton
          Left = 32
          Top = 505
          Width = 175
          Height = 38
          Caption = 'Expandir tudo'
          Kind = mbkSecondary
          ShowIcon = True
          IconKind = mikAdd
          OnClick = TreeClick
        end
        object CollapseTree: TDACButton
          Left = 219
          Top = 505
          Width = 175
          Height = 38
          Caption = 'Recolher tudo'
          Kind = mbkSecondary
          ShowIcon = True
          IconKind = mikMinus
          OnClick = TreeClick
        end
      end
    end
    object tsCharts: TTabSheet
      Caption = 'Gr'#225'ficos'
      object viewCharts: TDACScrollContainer
        Left = 0
        Top = 0
        Width = 978
        Height = 646
        Align = alClient
        AutoScroll = True
        BorderStyle = bsNone
        Appearance = mscaViewport
        ScrollBarMode = msbmAuto
        object headingCharts: TDACSystemText
          Left = 32
          Top = 20
          Width = 845
          Height = 40
          Role = mtrDisplay
          Tone = mttPrimary
          Bold = True
          Text = 'Gr'#225'ficos e linha do tempo'
        end
        object subtitleCharts: TDACSystemText
          Left = 32
          Top = 63
          Width = 856
          Height = 24
          Role = mtrSmall
          Tone = mttSecondary
          Bold = False
          Text = 'TDACChart e TDACStatusTimelineChart   /   S'#233'ries de exemplo.'
        end
        object ChartPanel0: TDACContainer
          Left = 32
          Top = 109
          Width = 428
          Height = 232
          ShowHeader = False
          ContentPadding = 0
          CornerRadius = 12
          object ChartCaption0: TDACSystemText
            Left = 18
            Top = 12
            Width = 380
            Height = 24
            Role = mtrBody
            Tone = mttPrimary
            Bold = True
            Text = 'Barras'
          end
          object demoBarChart: TDACChart
            Left = 12
            Top = 42
            Width = 404
            Height = 177
            Options.JSON =
              '{"animation":false,"color":["#2F9E22","#74D64A","#197661","#E0B846"],"grid":{"left":42,"right":22,"top":22,"bo' +
              'ttom":32},"xAxis":{"type":"category","data":["Jan","Fev","Mar","Abr","Mai","Jun","Jul","Ago"]},"yAxis":{"type"' +
              ':"value"},"series":[{"type":"bar","name":"Pedidos","data":[26,42,31,54,47,69,58,82],"itemStyle":{"borderRadius' +
              '":5}}]}'
          end
        end
        object ChartPanel1: TDACContainer
          Left = 474
          Top = 109
          Width = 428
          Height = 232
          ShowHeader = False
          ContentPadding = 0
          CornerRadius = 12
          object ChartCaption1: TDACSystemText
            Left = 18
            Top = 12
            Width = 380
            Height = 24
            Role = mtrBody
            Tone = mttPrimary
            Bold = True
            Text = 'Linha'
          end
          object demoLineChart: TDACChart
            Left = 12
            Top = 42
            Width = 404
            Height = 177
            Options.JSON =
              '{"animation":false,"color":["#2F9E22","#74D64A","#197661","#E0B846"],"grid":{"left":42,"right":22,"top":22,"bo' +
              'ttom":32},"xAxis":{"type":"category","data":["Jan","Fev","Mar","Abr","Mai","Jun","Jul","Ago"]},"yAxis":{"type"' +
              ':"value"},"series":[{"type":"line","name":"Meta","data":[35,38,41,45,50,54,60,68],"smooth":true}]}'
          end
        end
        object ChartPanel2: TDACContainer
          Left = 32
          Top = 358
          Width = 428
          Height = 232
          ShowHeader = False
          ContentPadding = 0
          CornerRadius = 12
          object ChartCaption2: TDACSystemText
            Left = 18
            Top = 12
            Width = 380
            Height = 24
            Role = mtrBody
            Tone = mttPrimary
            Bold = True
            Text = #193'rea'
          end
          object demoAreaChart: TDACChart
            Left = 12
            Top = 42
            Width = 404
            Height = 177
            Options.JSON =
              '{"animation":false,"color":["#2F9E22","#74D64A","#197661","#E0B846"],"grid":{"left":42,"right":22,"top":22,"bo' +
              'ttom":32},"xAxis":{"type":"category","data":["Jan","Fev","Mar","Abr","Mai","Jun","Jul","Ago"]},"yAxis":{"type"' +
              ':"value"},"series":[{"type":"line","name":"Meta","data":[35,38,41,45,50,54,60,68],"smooth":true,"areaStyle":{}' +
              '}]}'
          end
        end
        object ChartPanel3: TDACContainer
          Left = 474
          Top = 358
          Width = 428
          Height = 232
          ShowHeader = False
          ContentPadding = 0
          CornerRadius = 12
          object ChartCaption3: TDACSystemText
            Left = 18
            Top = 12
            Width = 380
            Height = 24
            Role = mtrBody
            Tone = mttPrimary
            Bold = True
            Text = 'Rosca'
          end
          object demoDoughnutChart: TDACChart
            Left = 12
            Top = 42
            Width = 404
            Height = 177
            Options.JSON =
              '{"animation":false,"color":["#2F9E22","#74D64A","#197661","#E0B846"],"series":[{"type":"pie","name":"Pedidos",' +
              '"radius":["52%","78%"],"label":{"show":false},"data":[{"name":"Entregues","value":68},{"name":"Em rota","value' +
              '":20},{"name":"Pendentes","value":12}]}]}'
          end
        end
        object demoStatusTimeline: TDACStatusTimelineChart
          Left = 32
          Top = 612
          Width = 872
          Height = 163
          CurrentState = stsOnline
          WindowStart = 45869.000000
          WindowFinish = 45870.000000
          Segments = <
            item
              StartAt = 45869.00000
              FinishAt = 45869.35000
              State = stsOnline
            end
            item
              StartAt = 45869.35000
              FinishAt = 45869.45000
              State = stsOffline
            end
            item
              StartAt = 45869.45000
              FinishAt = 45869.75000
              State = stsOnline
            end
            item
              StartAt = 45869.75000
              FinishAt = 45869.86000
              State = stsUnstable
            end
            item
              StartAt = 45869.86000
              FinishAt = 45870.00000
              State = stsOnline
            end>
        end
      end
    end
    object tsReport: TTabSheet
      Caption = 'Relat'#243'rios'
      object viewReport: TDACScrollContainer
        Left = 0
        Top = 0
        Width = 978
        Height = 646
        Align = alClient
        AutoScroll = True
        BorderStyle = bsNone
        Appearance = mscaViewport
        ScrollBarMode = msbmAuto
        object headingReport: TDACSystemText
          Left = 32
          Top = 20
          Width = 845
          Height = 40
          Role = mtrDisplay
          Tone = mttPrimary
          Bold = True
          Text = 'Pr'#233'via de relat'#243'rio'
        end
        object subtitleReport: TDACSystemText
          Left = 32
          Top = 63
          Width = 856
          Height = 24
          Role = mtrSmall
          Tone = mttSecondary
          Bold = False
          Text = 'TDACReportViewer   /   Navegue pelas p'#225'ginas da pr'#233'via demonstrativa.'
        end
        object demoReportViewer: TDACReportViewer
          Left = 32
          Top = 110
          Width = 872
          Height = 360
          PageCount = 5
          PageIndex = 1
        end
        object PrevPage: TDACButton
          Left = 32
          Top = 490
          Width = 160
          Height = 38
          Caption = 'Anterior'
          Kind = mbkSecondary
          ShowIcon = True
          IconKind = mikArrowLeft
          OnClick = ReportClick
        end
        object NextPage: TDACButton
          Left = 204
          Top = 490
          Width = 160
          Height = 38
          Caption = 'Pr'#243'xima'
          Kind = mbkSecondary
          ShowIcon = True
          IconKind = mikArrowRight
          OnClick = ReportClick
        end
        object ZoomOut: TDACButton
          Left = 614
          Top = 490
          Width = 139
          Height = 38
          Caption = 'Reduzir'
          Kind = mbkSecondary
          ShowIcon = True
          IconKind = mikMinus
          OnClick = ReportClick
        end
        object ZoomIn: TDACButton
          Left = 765
          Top = 490
          Width = 139
          Height = 38
          Caption = 'Ampliar'
          Kind = mbkSecondary
          ShowIcon = True
          IconKind = mikAdd
          OnClick = ReportClick
        end
      end
    end
  end
  object Backdrop: TDACBackdrop
    Left = 44
    Top = 586
  end
  object OrdersData: TClientDataSet
    Left = 80
    Top = 586
    Aggregates = <>
    Params = <>
  end
  object OrdersSource: TDataSource
    Left = 112
    Top = 586
    DataSet = OrdersData
  end
  object GroupsData: TClientDataSet
    Left = 152
    Top = 586
    Aggregates = <>
    Params = <>
  end
  object GroupsSource: TDataSource
    Left = 184
    Top = 586
    DataSet = GroupsData
  end
end
