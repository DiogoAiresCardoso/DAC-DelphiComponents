---
name: dac-entrega-componentes
description: "Integrar e entregar componentes da paleta DAC. Conferir registro VCL, pacotes Delphi, galeria, builds oficiais, compatibilidade com consumidores e evidências de regressão na criação e manutenção."
---

# Integração e entrega da DAC

Use o [roteiro de entrega e sua ficha de evidências](../../../docs/desenvolvimento/07-entrega.md). Dimensione o trabalho pelo contrato afetado. Para manutenção interna, preserve as ligações que já funcionam. Para uma classe pública nova, siga a cadeia completa.

## Confirmar a integração

1. Confira a unit e os descendentes. Diferencie o [registro para streaming](../../../Source/Controls/DAC.Components.Controls.Register.pas), a [paleta DAC Skia](../../../Source/DesignTime/DAC.Components.Design.Register.pas) e a associação UIA da janela. Somente classes destinadas ao desenvolvedor entram na paleta.
2. Ligue as units ao [pacote combinado](../../../Package/DACSkiaComponents.dpk), ao [projeto](../../../Package/DACSkiaComponents.dproj) e ao [Runtime](../../../Package/DACSkiaComponentsRuntime.dpk) quando necessário. O [Design](../../../Package/DACSkiaComponentsDesign.dpk) depende do Runtime. Mantenha APIs de design fora do runtime e preserve dependências opcionais. Confira os [caminhos de compilação](../../../docs/components/instalacao.md), inclusive `Source/Windowing`.
3. Integre a instância nomeada à página da família no [formulário oficial](../../../demo/Demo.Principal.dfm) e na [unit](../../../demo/Demo.Principal.pas). Demonstre as variantes atingidas com componentes da própria paleta. Mantenha regras reutilizáveis na biblioteca.
4. Confira o inventário de `CheckGallery` em [Demo.ValidacaoSkia](../../../demo/Demo.ValidacaoSkia.pas), os casos UIA e os totais publicados. Classes auxiliares registradas podem não estar na paleta. Revise catálogo e documentação afetados.

## Verificar e comunicar

- Teste exclusivamente no [Demo oficial](../../../demo/Demo.dproj), com seu único `Demo.exe` por configuração. Não gere aplicativos de validação. Compile as bibliotecas oficiais com o [build do projeto](../../../tools/build-oficial.ps1). Use `-Validar` na regressão, `-ValidarUIA` na automação e `-Capturar` quando precisar de evidência visual.
- Verifique o resultado de cada configuração e o arquivo efetivamente carregado. Uma BPL bloqueada pode deixar uma versão antiga instalada. Diferencie compilação, instalação no IDE e execução. Não substitua uma biblioteca em uso.
- Registre o que mudou, o contrato preservado, o cenário, as versões, o resultado e as lacunas. Indique a ordem de recompilação de pacotes e consumidores e a reversão aplicável. A compatibilidade de fonte e DFM não garante compatibilidade binária.
- Preserve o escopo do pedido. Publicação requer solicitação do usuário. Em um commit solicitado, separe fontes, casos do Demo e documentação dos artefatos gerados e alterações alheias.
