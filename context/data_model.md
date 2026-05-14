## Collections (3)
- users: email (String), display_name (String), photo_url (ImagePath), uid (String), created_time (DateTime), phone_number (String), role (String), is_admin (Boolean)
- campagnes: name (String), type (String), status (String), budget (Double), target_audience (String), description (String), max_leads (Integer), created_at (DateTime), updated_at (DateTime), start_date (String), end_date (String)
  - Used by: Compagne, CompagneDashboard
- leads: full_name (String), email (String), phone (String), company (String), status (String), source (String), notes (String), campaign_ref (DocumentReference), created_at (DateTime), updated_at (DateTime)
  - Used by: Lead, LeadPage

## Data Structs (1)
- MarketingIpInfo: ip (String), city (String), region (String), country (String), org (String)

