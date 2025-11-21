# Exchange Online Mailbox Storage Usage Exporter

Este repositório contém um script PowerShell que coleta estatísticas completas de armazenamento de todas as caixas de correio do **Exchange Online** e exporta os dados para um arquivo **CSV** organizado e detalhado.

O script é ideal para:
- Auditoria de capacidade
- Gestão de armazenamento
- Monitoramento de caixas grandes
- Inventário de mailboxes
- Relatórios administrativos

---

## 🚀 Funcionalidades

✔ Coleta informações de:
- Caixas de usuário  
- Caixas compartilhadas  
- Salas e equipamentos  
- Arquivos de arquivamento (Archive mailbox)  

✔ Extrai e converte automaticamente:
- Tamanho total da mailbox  
- Itens deletados  
- Recoverable Items (Dumpster)  
- Archive mailbox  
- Tamanho combinado (Primary + Archive)

✔ Permite:
- Filtrar caixas por domínio  
- Exportar CSV customizado  
- Ordenação automática das maiores caixas

✔ Usa:
- ExchangeOnlineManagement (EXO V3)
- Autenticação moderna

---

## 📦 Arquivo gerado

O script produz um CSV contendo colunas como:

- `DisplayName`
- `PrimarySmtpAddress`
- `RecipientTypeDetails`
- `Mailbox_TotalItemSize_GB`
- `Mailbox_DeletedSize_GB`
- `Mailbox_Recoverable_GB`
- `Archive_TotalItemSize_GB`
- `Total_Combined_GB`

Perfeito para Excel, Power BI, relatórios e auditorias.

---

## 🛠 Pré-requisitos

- PowerShell 5.1 **ou** PowerShell 7+
- Módulo **ExchangeOnlineManagement**
- Permissões para rodar `Get-EXOMailbox` e `Get-EXOMailboxStatistics`

Instalar manualmente:

```powershell
Install-Module ExchangeOnlineManagement -Scope CurrentUser
