## Pages (8)
- HomePage [`Scaffold_v1ek4b4m`]
  - (no incoming navigation)
- Auth1 [`Scaffold_11cx44cd`]
  - Navigates to: MainDashboard
- Compagne [`Scaffold_pew1hs3t`]
  - Queries: campagnes
- Lead [`Scaffold_9s86tb2j`]
  - Navigates to: LeadPage
  - Queries: leads
- CompagneDashboard [`Scaffold_ts4zzp79`]
  - Navigates to: Compagne
  - Queries: campagnes
- LeadPage [`Scaffold_gqb9kvdi`]
  - Queries: leads
- MainDashboard [`Scaffold_0etk7vqu`] [initial]
  - Navigates to: Auth1, CompagneDashboard, Lead, MarketingAPIs
- MarketingAPIs [`Scaffold_s453ljg8`] → marketing-apis
  - State: campaignLandingUrl (String), qrUrl (String), visitorIp (String), visitorCity (String), visitorRegion (String), visitorCountry (String), visitorOrg (String), audienceSuggestion (String)

