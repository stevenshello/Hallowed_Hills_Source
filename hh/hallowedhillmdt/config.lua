Config = {}

Config.Command = 'mdt'
Config.OpenForJobs = {
    police = true,
    sheriff = true,
    state = true,
    judge = true,
    justice = true,
    chiefjustice = true,
    chief_justice = true,
    lawyer = true,
    attorney = true,
    paralegal = true,
    publicdefender = true,
    public_defender = true,
    prosecutor = true,
    da = true,
    districtattorney = true,
    district_attorney = true,
    assistantda = true,
    corrections = true,
    prison = true
}

Config.ManagementGrades = {
    police = 4,
    sheriff = 4
}

-- Sergeant and up can change threat level.
Config.ThreatManagementGrades = {
    police = 2,
    sheriff = 2,
    state = 2
}

-- Keep this aligned with [hd]/hh_dojdoc_suite/config.lua RoleAccess.
Config.DojRoleAccess = {
    judge = {
        judge = 0,
        chief_justice = 0,
        chiefjustice = 0,
        seniorjudge = 0,
        justice = 0
    },
    prosecutor = {
        da = 0,
        district_attorney = 0,
        districtattorney = 0,
        assistantda = 0,
        prosecutor = 0
    },
    defense = {
        lawyer = 0,
        attorney = 0,
        paralegal = 0,
        public_defender = 0,
        publicdefender = 0
    },
    corrections = {
        corrections = 0,
        prison = 0
    },
    police = {
        police = 0,
        sheriff = 0,
        state = 0
    }
}

Config.ThreatLevels = {
    { key = 'green', label = 'Green', color = '#2ecc71' },
    { key = 'amber', label = 'Amber', color = '#f1c40f' },
    { key = 'red', label = 'Red', color = '#e74c3c' },
    { key = 'martial', label = 'Martial', color = '#8e44ad' }
}

-- Define remaining chapters for processing
_remainingChapters = {}

Config.CriminalCode = {
{
        chapter = 'Chapter 1000',
        title = 'Conspiracy to Commit Corruption',
        sections = {
            {
                section = 'Section 1000',
                title = 'Conspiracy to Commit Corruption',
                charges = {
                    {
                        code = 'CHG-1000',
                        title = 'Conspiracy to Commit Corruption',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1002',
        title = 'Third Degree Arson',
        sections = {
            {
                section = 'Section 1002',
                title = 'Third Degree Arson',
                charges = {
                    {
                        code = 'CHG-1002',
                        title = 'Third Degree Arson',
                        fine = "5000-15000",
                        jail = "4-8",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1003',
        title = 'First Degree Bombing Public Infrastructure',
        sections = {
            {
                section = 'Section 1003',
                title = 'First Degree Bombing Public Infrastructure',
                charges = {
                    {
                        code = 'CHG-1003',
                        title = 'First Degree Bombing Public Infrastructure',
                        fine = "500-1500",
                        jail = "18-22",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1004',
        title = 'First Degree Drive-by Shooting',
        sections = {
            {
                section = 'Section 1004',
                title = 'First Degree Drive-by Shooting',
                charges = {
                    {
                        code = 'CHG-1004',
                        title = 'First Degree Drive-by Shooting',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1005',
        title = 'Second Degree Kidnapping',
        sections = {
            {
                section = 'Section 1005',
                title = 'Second Degree Kidnapping',
                charges = {
                    {
                        code = 'CHG-1005',
                        title = 'Second Degree Kidnapping',
                        fine = "5000-15000",
                        jail = "10-14",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1006',
        title = 'Second Degree Gang Activity',
        sections = {
            {
                section = 'Section 1006',
                title = 'Second Degree Gang Activity',
                charges = {
                    {
                        code = 'CHG-1006',
                        title = 'Second Degree Gang Activity',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1007',
        title = 'Conspiracy to Commit Burglary',
        sections = {
            {
                section = 'Section 1007',
                title = 'Conspiracy to Commit Burglary',
                charges = {
                    {
                        code = 'CHG-1007',
                        title = 'Conspiracy to Commit Burglary',
                        fine = "5000-15000",
                        jail = "6-10",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1008',
        title = 'Conspiracy to Commit Drive-by Shooting',
        sections = {
            {
                section = 'Section 1008',
                title = 'Conspiracy to Commit Drive-by Shooting',
                charges = {
                    {
                        code = 'CHG-1008',
                        title = 'Conspiracy to Commit Drive-by Shooting',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1009',
        title = 'Second Degree Corruption',
        sections = {
            {
                section = 'Section 1009',
                title = 'Second Degree Corruption',
                charges = {
                    {
                        code = 'CHG-1009',
                        title = 'Second Degree Corruption',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1010',
        title = 'Second Degree Interference with Aircraft Operations',
        sections = {
            {
                section = 'Section 1010',
                title = 'Second Degree Interference with Aircraft Operations',
                charges = {
                    {
                        code = 'CHG-1010',
                        title = 'Second Degree Interference with Aircraft Operations',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1011',
        title = 'Second Degree Grand Theft Auto',
        sections = {
            {
                section = 'Section 1011',
                title = 'Second Degree Grand Theft Auto',
                charges = {
                    {
                        code = 'CHG-1011',
                        title = 'Second Degree Grand Theft Auto',
                        fine = "5000-15000",
                        jail = "1-5",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1012',
        title = 'Third Degree Illegal Firearm Possession',
        sections = {
            {
                section = 'Section 1012',
                title = 'Third Degree Illegal Firearm Possession',
                charges = {
                    {
                        code = 'CHG-1012',
                        title = 'Third Degree Illegal Firearm Possession',
                        fine = "5000-15000",
                        jail = "3-7",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1013',
        title = 'Third Degree Wire Fraud',
        sections = {
            {
                section = 'Section 1013',
                title = 'Third Degree Wire Fraud',
                charges = {
                    {
                        code = 'CHG-1013',
                        title = 'Third Degree Wire Fraud',
                        fine = "5000-15000",
                        jail = "1-5",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1014',
        title = 'Attempted Murder',
        sections = {
            {
                section = 'Section 1014',
                title = 'Attempted Murder',
                charges = {
                    {
                        code = 'CHG-1014',
                        title = 'Attempted Murder',
                        fine = "500-1500",
                        jail = "23-27",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1015',
        title = 'Conspiracy to Commit Felony Evading Police',
        sections = {
            {
                section = 'Section 1015',
                title = 'Conspiracy to Commit Felony Evading Police',
                charges = {
                    {
                        code = 'CHG-1015',
                        title = 'Conspiracy to Commit Felony Evading Police',
                        fine = "500-1500",
                        jail = "3-7",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1016',
        title = 'Second Degree Drug Manufacturing',
        sections = {
            {
                section = 'Section 1016',
                title = 'Second Degree Drug Manufacturing',
                charges = {
                    {
                        code = 'CHG-1016',
                        title = 'Second Degree Drug Manufacturing',
                        fine = "5000-15000",
                        jail = "6-10",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
     
                            
    chapter = 'Chapter 1018',
        title = 'Third Degree Illegal Discharge of a Firearm',
        sections = {
            {
                section = 'Section 1018',
                title = 'Third Degree Illegal Discharge of a Firearm',
                charges = {
                    {
                        code = 'CHG-1018',
                        title = 'Third Degree Illegal Discharge of a Firearm',
                        fine = "5000-15000",
                        jail = "3-7",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1019',
        title = 'Conspiracy to Commit Drug Distribution',
        sections = {
            {
                section = 'Section 1019',
                title = 'Conspiracy to Commit Drug Distribution',
                charges = {
                    {
                        code = 'CHG-1019',
                        title = 'Conspiracy to Commit Drug Distribution',
                        fine = "5000-15000",
                        jail = "6-10",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1020',
        title = 'Aggravated Drug Distribution',
        sections = {
            {
                section = 'Section 1020',
                title = 'Aggravated Drug Distribution',
                charges = {
                    {
                        code = 'CHG-1020',
                        title = 'Aggravated Drug Distribution',
                        fine = "5000-15000",
                        jail = "6-10",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1021',
        title = 'Aggravated Wire Fraud',
        sections = {
            {
                section = 'Section 1021',
                title = 'Aggravated Wire Fraud',
                charges = {
                    {
                        code = 'CHG-1021',
                        title = 'Aggravated Wire Fraud',
                        fine = "5000-15000",
                        jail = "1-5",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1022',
        title = 'Second Degree Possession of Counterfeit Currency',
        sections = {
            {
                section = 'Section 1022',
                title = 'Second Degree Possession of Counterfeit Currency',
                charges = {
                    {
                        code = 'CHG-1022',
                        title = 'Second Degree Possession of Counterfeit Currency',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1023',
        title = 'Attempted Burglary',
        sections = {
            {
                section = 'Section 1023',
                title = 'Attempted Burglary',
                charges = {
                    {
                        code = 'CHG-1023',
                        title = 'Attempted Burglary',
                        fine = "5000-15000",
                        jail = "6-10",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1024',
        title = 'Attempted Cybercrime - Unauthorized Access',
        sections = {
            {
                section = 'Section 1024',
                title = 'Attempted Cybercrime - Unauthorized Access',
                charges = {
                    {
                        code = 'CHG-1024',
                        title = 'Attempted Cybercrime - Unauthorized Access',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1025',
        title = 'Attempted Blackmail',
        sections = {
            {
                section = 'Section 1025',
                title = 'Attempted Blackmail',
                charges = {
                    {
                        code = 'CHG-1025',
                        title = 'Attempted Blackmail',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1026',
        title = 'Second Degree Use of Explosive Device',
        sections = {
            {
                section = 'Section 1026',
                title = 'Second Degree Use of Explosive Device',
                charges = {
                    {
                        code = 'CHG-1026',
                        title = 'Second Degree Use of Explosive Device',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1027',
        title = 'Attempted Illegal Discharge of a Firearm',
        sections = {
            {
                section = 'Section 1027',
                title = 'Attempted Illegal Discharge of a Firearm',
                charges = {
                    {
                        code = 'CHG-1027',
                        title = 'Attempted Illegal Discharge of a Firearm',
                        fine = "5000-15000",
                        jail = "3-7",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1030',
        title = 'Conspiracy to Commit Racketeering',
        sections = {
            {
                section = 'Section 1030',
                title = 'Conspiracy to Commit Racketeering',
                charges = {
                    {
                        code = 'CHG-1030',
                        title = 'Conspiracy to Commit Racketeering',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1031',
        title = 'Third Degree Evidence Tampering',
        sections = {
            {
                section = 'Section 1031',
                title = 'Third Degree Evidence Tampering',
                charges = {
                    {
                        code = 'CHG-1031',
                        title = 'Third Degree Evidence Tampering',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1032',
        title = 'First Degree Gang Activity',
        sections = {
            {
                section = 'Section 1032',
                title = 'First Degree Gang Activity',
                charges = {
                    {
                        code = 'CHG-1032',
                        title = 'First Degree Gang Activity',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1033',
        title = 'First Degree Assault on a Peace Officer',
        sections = {
            {
                section = 'Section 1033',
                title = 'First Degree Assault on a Peace Officer',
                charges = {
                    {
                        code = 'CHG-1033',
                        title = 'First Degree Assault on a Peace Officer',
                        fine = "5000-15000",
                        jail = "4-8",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1034',
        title = 'Attempted Bribery of Public Official',
        sections = {
            {
                section = 'Section 1034',
                title = 'Attempted Bribery of Public Official',
                charges = {
                    {
                        code = 'CHG-1034',
                        title = 'Attempted Bribery of Public Official',
                        fine = "500-1500",
                        jail = "1-5",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1036',
        title = 'Aggravated Smuggling Controlled Substances',
        sections = {
            {
                section = 'Section 1036',
                title = 'Aggravated Smuggling Controlled Substances',
                charges = {
                    {
                        code = 'CHG-1036',
                        title = 'Aggravated Smuggling Controlled Substances',
                        fine = "500-1500",
                        jail = "1-5",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1037',
        title = 'Second Degree Aircraft Hijacking',
        sections = {
            {
                section = 'Section 1037',
                title = 'Second Degree Aircraft Hijacking',
                charges = {
                    {
                        code = 'CHG-1037',
                        title = 'Second Degree Aircraft Hijacking',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1038',
        title = 'Aggravated Assault on a Peace Officer',
        sections = {
            {
                section = 'Section 1038',
                title = 'Aggravated Assault on a Peace Officer',
                charges = {
                    {
                        code = 'CHG-1038',
                        title = 'Aggravated Assault on a Peace Officer',
                        fine = "5000-15000",
                        jail = "6-10",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1039',
        title = 'Conspiracy to Commit Extortion',
        sections = {
            {
                section = 'Section 1039',
                title = 'Conspiracy to Commit Extortion',
                charges = {
                    {
                        code = 'CHG-1039',
                        title = 'Conspiracy to Commit Extortion',
                        fine = "500-1500",
                        jail = "18-22",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                                   


                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1042',
        title = 'Third Degree Aircraft Hijacking',
        sections = {
            {
                section = 'Section 1042',
                title = 'Third Degree Aircraft Hijacking',
                charges = {
                    {
                        code = 'CHG-1042',
                        title = 'Third Degree Aircraft Hijacking',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1043',
        title = 'Third Degree Money Laundering',
        sections = {
            {
                section = 'Section 1043',
                title = 'Third Degree Money Laundering',
                charges = {
                    {
                        code = 'CHG-1043',
                        title = 'Third Degree Money Laundering',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1044',
        title = 'Conspiracy to Commit Kidnapping',
        sections = {
            {
                section = 'Section 1044',
                title = 'Conspiracy to Commit Kidnapping',
                charges = {
                    {
                        code = 'CHG-1044',
                        title = 'Conspiracy to Commit Kidnapping',
                        fine = "5000-15000",
                        jail = "10-14",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1045',
        title = 'Attempted Identity Fraud',
        sections = {
            {
                section = 'Section 1045',
                title = 'Attempted Identity Fraud',
                charges = {
                    {
                        code = 'CHG-1045',
                        title = 'Attempted Identity Fraud',
                        fine = "5000-15000",
                        jail = "1-5",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1046',
        title = 'Conspiracy to Commit Terrorism',
        sections = {
            {
                section = 'Section 1046',
                title = 'Conspiracy to Commit Terrorism',
                charges = {
                    {
                        code = 'CHG-1046',
                        title = 'Conspiracy to Commit Terrorism',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1047',
        title = 'Attempted Use of Explosive Device',
        sections = {
            {
                section = 'Section 1047',
                title = 'Attempted Use of Explosive Device',
                charges = {
                    {
                        code = 'CHG-1047',
                        title = 'Attempted Use of Explosive Device',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1048',
        title = 'Second Degree Evidence Tampering',
        sections = {
            {
                section = 'Section 1048',
                title = 'Second Degree Evidence Tampering',
                charges = {
                    {
                        code = 'CHG-1048',
                        title = 'Second Degree Evidence Tampering',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1050',
        title = 'Third Degree Bank Fraud',
        sections = {
            {
                section = 'Section 1050',
                title = 'Third Degree Bank Fraud',
                charges = {
                    {
                        code = 'CHG-1050',
                        title = 'Third Degree Bank Fraud',
                        fine = "5000-15000",
                        jail = "1-5",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1051',
        title = 'Aggravated Blackmail',
        sections = {
            {
                section = 'Section 1051',
                title = 'Aggravated Blackmail',
                charges = {
                    {
                        code = 'CHG-1051',
                        title = 'Aggravated Blackmail',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1052',
        title = 'Third Degree Kidnapping',
        sections = {
            {
                section = 'Section 1052',
                title = 'Third Degree Kidnapping',
                charges = {
                    {
                        code = 'CHG-1052',
                        title = 'Third Degree Kidnapping',
                        fine = "5000-15000",
                        jail = "10-14",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1055',
        title = 'Aggravated Possession of Restricted Weapon',
        sections = {
            {
                section = 'Section 1055',
                title = 'Aggravated Possession of Restricted Weapon',
                charges = {
                    {
                        code = 'CHG-1055',
                        title = 'Aggravated Possession of Restricted Weapon',
                        fine = "5000-15000",
                        jail = "3-7",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1057',
        title = 'Conspiracy to Commit Aggravated Assault',
        sections = {
            {
                section = 'Section 1057',
                title = 'Conspiracy to Commit Aggravated Assault',
                charges = {
                    {
                        code = 'CHG-1057',
                        title = 'Conspiracy to Commit Aggravated Assault',
                        fine = "5000-15000",
                        jail = "4-8",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1058',
        title = 'First Degree Drug Trafficking',
        sections = {
            {
                section = 'Section 1058',
                title = 'First Degree Drug Trafficking',
                charges = {
                    {
                        code = 'CHG-1058',
                        title = 'First Degree Drug Trafficking',
                        fine = "5000-15000",
                        jail = "6-10",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1059',
        title = 'Attempted Drug Trafficking',
        sections = {
            {
                section = 'Section 1059',
                title = 'Attempted Drug Trafficking',
                charges = {
                    {
                        code = 'CHG-1059',
                        title = 'Attempted Drug Trafficking',
                        fine = "5000-15000",
                        jail = "6-10",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1060',
        title = 'Third Degree Reckless Driving',
        sections = {
            {
                section = 'Section 1060',
                title = 'Third Degree Reckless Driving',
                charges = {
                    {
                        code = 'CHG-1060',
                        title = 'Third Degree Reckless Driving',
                        fine = "500-1500",
                        jail = "2-6",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1062',
        title = 'Third Degree Aggravated Assault',
        sections = {
            {
                section = 'Section 1062',
                title = 'Third Degree Aggravated Assault',
                charges = {
                    {
                        code = 'CHG-1062',
                        title = 'Third Degree Aggravated Assault',
                        fine = "5000-15000",
                        jail = "4-8",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
       



        chapter = 'Chapter 1064',
        title = 'Aggravated Witness Tampering',
        sections = {
            {
                section = 'Section 1064',
                title = 'Aggravated Witness Tampering',
                charges = {
                    {
                        code = 'CHG-1064',
                        title = 'Aggravated Witness Tampering',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1065',
        title = 'First Degree Kidnapping',
        sections = {
            {
                section = 'Section 1065',
                title = 'First Degree Kidnapping',
                charges = {
                    {
                        code = 'CHG-1065',
                        title = 'First Degree Kidnapping',
                        fine = "5000-15000",
                        jail = "10-14",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1066',
        title = 'Conspiracy to Commit Aggravated Arson',
        sections = {
            {
                section = 'Section 1066',
                title = 'Conspiracy to Commit Aggravated Arson',
                charges = {
                    {
                        code = 'CHG-1066',
                        title = 'Conspiracy to Commit Aggravated Arson',
                        fine = "5000-15000",
                        jail = "4-8",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1067',
        title = 'Aggravated False Imprisonment',
        sections = {
            {
                section = 'Section 1067',
                title = 'Aggravated False Imprisonment',
                charges = {
                    {
                        code = 'CHG-1067',
                        title = 'Aggravated False Imprisonment',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1069',
        title = 'Conspiracy to Commit Use of Weapon in Commission of a Felony',
        sections = {
            {
                section = 'Section 1069',
                title = 'Conspiracy to Commit Use of Weapon in Commission of a Felony',
                charges = {
                    {
                        code = 'CHG-1069',
                        title = 'Conspiracy to Commit Use of Weapon in Commission of a Felony',
                        fine = "5000-15000",
                        jail = "3-7",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1070',
        title = 'Aggravated Bribery of Public Official',
        sections = {
            {
                section = 'Section 1070',
                title = 'Aggravated Bribery of Public Official',
                charges = {
                    {
                        code = 'CHG-1070',
                        title = 'Aggravated Bribery of Public Official',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1073',
        title = 'Third Degree Bombing Public Infrastructure',
        sections = {
            {
                section = 'Section 1073',
                title = 'Third Degree Bombing Public Infrastructure',
                charges = {
                    {
                        code = 'CHG-1073',
                        title = 'Third Degree Bombing Public Infrastructure',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1074',
        title = 'Third Degree Bank Robbery',
        sections = {
            {
                section = 'Section 1074',
                title = 'Third Degree Bank Robbery',
                charges = {
                    {
                        code = 'CHG-1074',
                        title = 'Third Degree Bank Robbery',
                        fine = "5000-15000",
                        jail = "13-17",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1075',
        title = 'Third Degree Perjury',
        sections = {
            {
                section = 'Section 1075',
                title = 'Third Degree Perjury',
                charges = {
                    {
                        code = 'CHG-1075',
                        title = 'Third Degree Perjury',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1077',
        title = 'Second Degree Money Laundering',
        sections = {
            {
                section = 'Section 1077',
                title = 'Second Degree Money Laundering',
                charges = {
                    {
                        code = 'CHG-1077',
                        title = 'Second Degree Money Laundering',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1078',
        title = 'Second Degree Counterfeiting Currency',
        sections = {
            {
                section = 'Section 1078',
                title = 'Second Degree Counterfeiting Currency',
                charges = {
                    {
                        code = 'CHG-1078',
                        title = 'Second Degree Counterfeiting Currency',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1079',
        title = 'Second Degree Fraud',
        sections = {
            {
                section = 'Section 1079',
                title = 'Second Degree Fraud',
                charges = {
                    {
                        code = 'CHG-1079',
                        title = 'Second Degree Fraud',
                        fine = "5000-15000",
                        jail = "1-5",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1081',
        title = 'Aggravated Escape from Custody',
        sections = {
            {
                section = 'Section 1081',
                title = 'Aggravated Escape from Custody',
                charges = {
                    {
                        code = 'CHG-1081',
                        title = 'Aggravated Escape from Custody',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1082',
        title = 'Aggravated Reckless Driving',
        sections = {
            {
                section = 'Section 1082',
                title = 'Aggravated Reckless Driving',
                charges = {
                    {
                        code = 'CHG-1082',
                        title = 'Aggravated Reckless Driving',
                        fine = "500-1500",
                        jail = "2-6",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1083',
        title = 'First Degree Arson',
        sections = {
            {
                section = 'Section 1083',
                title = 'First Degree Arson',
                charges = {
                    {
                        code = 'CHG-1083',
                        title = 'First Degree Arson',
                        fine = "5000-15000",
                        jail = "4-8",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1084',
        title = 'Conspiracy to Commit Attempted Murder',
        sections = {
            {
                section = 'Section 1084',
                title = 'Conspiracy to Commit Attempted Murder',
                charges = {
                    {
                        code = 'CHG-1084',
                        title = 'Conspiracy to Commit Attempted Murder',
                        fine = "500-1500",
                        jail = "23-27",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1085',
        title = 'Third Degree Terrorism',
        sections = {
            {
                section = 'Section 1085',
                title = 'Third Degree Terrorism',
                charges = {
                    {
                        code = 'CHG-1085',
                        title = 'Third Degree Terrorism',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1086',
        title = 'Second Degree Terrorism',
        sections = {
            {
                section = 'Section 1086',
                title = 'Second Degree Terrorism',
                charges = {
                    {
                        code = 'CHG-1086',
                        title = 'Second Degree Terrorism',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1087',
        title = 'Conspiracy to Commit Weapons Trafficking',
        sections = {
            {
                section = 'Section 1087',
                title = 'Conspiracy to Commit Weapons Trafficking',
                charges = {
                    {
                        code = 'CHG-1087',
                        title = 'Conspiracy to Commit Weapons Trafficking',
                        fine = "5000-15000",
                        jail = "3-7",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1088',
        title = 'Aggravated Extortion',
        sections = {
            {
                section = 'Section 1088',
                title = 'Aggravated Extortion',
                charges = {
                    {
                        code = 'CHG-1088',
                        title = 'Aggravated Extortion',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1089',
        title = 'Second Degree Bank Robbery',
        sections = {
            {
                section = 'Section 1089',
                title = 'Second Degree Bank Robbery',
                charges = {
                    {
                        code = 'CHG-1089',
                        title = 'Second Degree Bank Robbery',
                        fine = "5000-15000",
                        jail = "13-17",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1091',
        title = 'Attempted Counterfeiting Currency',
        sections = {
            {
                section = 'Section 1091',
                title = 'Attempted Counterfeiting Currency',
                charges = {
                    {
                        code = 'CHG-1091',
                        title = 'Attempted Counterfeiting Currency',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1092',
        title = 'Attempted Terrorism',
        sections = {
            {
                section = 'Section 1092',
                title = 'Attempted Terrorism',
                charges = {
                    {
                        code = 'CHG-1092',
                        title = 'Attempted Terrorism',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1093',
        title = 'Attempted Perjury',
        sections = {
            {
                section = 'Section 1093',
                title = 'Attempted Perjury',
                charges = {
                    {
                        code = 'CHG-1093',
                        title = 'Attempted Perjury',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1095',
        title = 'Aggravated Drive-by Shooting',
        sections = {
            {
                section = 'Section 1095',
                title = 'Aggravated Drive-by Shooting',
                charges = {
                    {
                        code = 'CHG-1095',
                        title = 'Aggravated Drive-by Shooting',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1096',
        title = 'Attempted Obstruction of Justice',
        sections = {
            {
                section = 'Section 1096',
                title = 'Attempted Obstruction of Justice',
                charges = {
                    {
                        code = 'CHG-1096',
                        title = 'Attempted Obstruction of Justice',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1098',
        title = 'Third Degree Reckless Endangerment',
        sections = {
            {
                section = 'Section 1098',
                title = 'Third Degree Reckless Endangerment',
                charges = {
                    {
                        code = 'CHG-1098',
                        title = 'Third Degree Reckless Endangerment',
                        fine = "500-1500",
                        jail = "2-6",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1099',
        title = 'Second Degree Attempted Murder',
        sections = {
            {
                section = 'Section 1099',
                title = 'Second Degree Attempted Murder',
                charges = {
                    {
                        code = 'CHG-1099',
                        title = 'Second Degree Attempted Murder',
                        fine = "500-1500",
                        jail = "23-27",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1101',
        title = 'Aggravated Manslaughter',
        sections = {
            {
                section = 'Section 1101',
                title = 'Aggravated Manslaughter',
                charges = {
                    {
                        code = 'CHG-1101',
                        title = 'Aggravated Manslaughter',
                        fine = "5000-15000",
                        jail = "4-8",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1102',
        title = 'First Degree Fraud',
        sections = {
            {
                section = 'Section 1102',
                title = 'First Degree Fraud',
                charges = {
                    {
                        code = 'CHG-1102',
                        title = 'First Degree Fraud',
                        fine = "5000-15000",
                        jail = "1-5",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1103',
        title = 'Second Degree Illegal Discharge of a Firearm',
        sections = {
            {
                section = 'Section 1103',
                title = 'Second Degree Illegal Discharge of a Firearm',
                charges = {
                    {
                        code = 'CHG-1103',
                        title = 'Second Degree Illegal Discharge of a Firearm',
                        fine = "5000-15000",
                        jail = "3-7",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1104',
        title = 'Conspiracy to Commit Destruction of Government Property',
        sections = {
            {
                section = 'Section 1104',
                title = 'Conspiracy to Commit Destruction of Government Property',
                charges = {
                    {
                        code = 'CHG-1104',
                        title = 'Conspiracy to Commit Destruction of Government Property',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1105',
        title = 'Third Degree Resisting Arrest',
        sections = {
            {
                section = 'Section 1105',
                title = 'Third Degree Resisting Arrest',
                charges = {
                    {
                        code = 'CHG-1105',
                        title = 'Third Degree Resisting Arrest',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1106',
        title = 'Second Degree Burglary',
        sections = {
            {
                section = 'Section 1106',
                title = 'Second Degree Burglary',
                charges = {
                    {
                        code = 'CHG-1106',
                        title = 'Second Degree Burglary',
                        fine = "5000-15000",
                        jail = "6-10",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1107',
        title = 'Attempted Aggravated Assault',
        sections = {
            {
                section = 'Section 1107',
                title = 'Attempted Aggravated Assault',
                charges = {
                    {
                        code = 'CHG-1107',
                        title = 'Attempted Aggravated Assault',
                        fine = "5000-15000",
                        jail = "4-8",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1108',
        title = 'Attempted Sabotage of Infrastructure',
        sections = {
            {
                section = 'Section 1108',
                title = 'Attempted Sabotage of Infrastructure',
                charges = {
                    {
                        code = 'CHG-1108',
                        title = 'Attempted Sabotage of Infrastructure',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1109',
        title = 'Conspiracy to Commit Possession of Stolen Property',
        sections = {
            {
                section = 'Section 1109',
                title = 'Conspiracy to Commit Possession of Stolen Property',
                charges = {
                    {
                        code = 'CHG-1109',
                        title = 'Conspiracy to Commit Possession of Stolen Property',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1111',
        title = 'First Degree Smuggling Controlled Substances',
        sections = {
            {
                section = 'Section 1111',
                title = 'First Degree Smuggling Controlled Substances',
                charges = {
                    {
                        code = 'CHG-1111',
                        title = 'First Degree Smuggling Controlled Substances',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1112',
        title = 'Conspiracy to Commit Arson',
        sections = {
            {
                section = 'Section 1112',
                title = 'Conspiracy to Commit Arson',
                charges = {
                    {
                        code = 'CHG-1112',
                        title = 'Conspiracy to Commit Arson',
                        fine = "5000-15000",
                        jail = "4-8",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1113',
        title = 'Second Degree Illegal Importation of Weapons',
        sections = {
            {
                section = 'Section 1113',
                title = 'Second Degree Illegal Importation of Weapons',
                charges = {
                    {
                        code = 'CHG-1113',
                        title = 'Second Degree Illegal Importation of Weapons',
                        fine = "5000-15000",
                        jail = "3-7",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1115',
        title = 'Third Degree Possession of Explosives',
        sections = {
            {
                section = 'Section 1115',
                title = 'Third Degree Possession of Explosives',
                charges = {
                    {
                        code = 'CHG-1115',
                        title = 'Third Degree Possession of Explosives',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1116',
        title = 'Second Degree Terroristic Threats',
        sections = {
            {
                section = 'Section 1116',
                title = 'Second Degree Terroristic Threats',
                charges = {
                    {
                        code = 'CHG-1116',
                        title = 'Second Degree Terroristic Threats',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1118',
        title = 'Second Degree Drive-by Shooting',
        sections = {
            {
                section = 'Section 1118',
                title = 'Second Degree Drive-by Shooting',
                charges = {
                    {
                        code = 'CHG-1118',
                        title = 'Second Degree Drive-by Shooting',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1119',
        title = 'Attempted Attempted Murder',
        sections = {
            {
                section = 'Section 1119',
                title = 'Attempted Attempted Murder',
                charges = {
                    {
                        code = 'CHG-1119',
                        title = 'Attempted Attempted Murder',
                        fine = "500-1500",
                        jail = "23-27",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1121',
        title = 'Second Degree Bank Fraud',
        sections = {
            {
                section = 'Section 1121',
                title = 'Second Degree Bank Fraud',
                charges = {
                    {
                        code = 'CHG-1121',
                        title = 'Second Degree Bank Fraud',
                        fine = "5000-15000",
                        jail = "1-5",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1122',
        title = 'Attempted Possession of Restricted Weapon',
        sections = {
            {
                section = 'Section 1122',
                title = 'Attempted Possession of Restricted Weapon',
                charges = {
                    {
                        code = 'CHG-1122',
                        title = 'Attempted Possession of Restricted Weapon',
                        fine = "5000-15000",
                        jail = "3-7",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1123',
        title = 'Attempted Drug Distribution',
        sections = {
            {
                section = 'Section 1123',
                title = 'Attempted Drug Distribution',
                charges = {
                    {
                        code = 'CHG-1123',
                        title = 'Attempted Drug Distribution',
                        fine = "5000-15000",
                        jail = "6-10",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1127',
        title = 'First Degree Money Laundering',
        sections = {
            {
                section = 'Section 1127',
                title = 'First Degree Money Laundering',
                charges = {
                    {
                        code = 'CHG-1127',
                        title = 'First Degree Money Laundering',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1128',
        title = 'Third Degree Blackmail',
        sections = {
            {
                section = 'Section 1128',
                title = 'Third Degree Blackmail',
                charges = {
                    {
                        code = 'CHG-1128',
                        title = 'Third Degree Blackmail',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1129',
        title = 'Conspiracy to Commit Sabotage of Infrastructure',
        sections = {
            {
                section = 'Section 1129',
                title = 'Conspiracy to Commit Sabotage of Infrastructure',
                charges = {
                    {
                        code = 'CHG-1129',
                        title = 'Conspiracy to Commit Sabotage of Infrastructure',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1130',
        title = 'Aggravated Murder',
        sections = {
            {
                section = 'Section 1130',
                title = 'Aggravated Murder',
                charges = {
                    {
                        code = 'CHG-1130',
                        title = 'Aggravated Murder',
                        fine = "500-1500",
                        jail = "23-27",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1131',
        title = 'Third Degree Witness Tampering',
        sections = {
            {
                section = 'Section 1131',
                title = 'Third Degree Witness Tampering',
                charges = {
                    {
                        code = 'CHG-1131',
                        title = 'Third Degree Witness Tampering',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1132',
        title = 'Attempted Weapons Trafficking',
        sections = {
            {
                section = 'Section 1132',
                title = 'Attempted Weapons Trafficking',
                charges = {
                    {
                        code = 'CHG-1132',
                        title = 'Attempted Weapons Trafficking',
                        fine = "5000-15000",
                        jail = "3-7",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1133',
        title = 'Attempted Illegal Firearm Possession',
        sections = {
            {
                section = 'Section 1133',
                title = 'Attempted Illegal Firearm Possession',
                charges = {
                    {
                        code = 'CHG-1133',
                        title = 'Attempted Illegal Firearm Possession',
                        fine = "5000-15000",
                        jail = "3-7",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1134',
        title = 'First Degree Aircraft Hijacking',
        sections = {
            {
                section = 'Section 1134',
                title = 'First Degree Aircraft Hijacking',
                charges = {
                    {
                        code = 'CHG-1134',
                        title = 'First Degree Aircraft Hijacking',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1135',
        title = 'First Degree Bank Fraud',
        sections = {
            {
                section = 'Section 1135',
                title = 'First Degree Bank Fraud',
                charges = {
                    {
                        code = 'CHG-1135',
                        title = 'First Degree Bank Fraud',
                        fine = "5000-15000",
                        jail = "1-5",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1136',
        title = 'Aggravated Illegal Importation of Weapons',
        sections = {
            {
                section = 'Section 1136',
                title = 'Aggravated Illegal Importation of Weapons',
                charges = {
                    {
                        code = 'CHG-1136',
                        title = 'Aggravated Illegal Importation of Weapons',
                        fine = "5000-15000",
                        jail = "3-7",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1138',
        title = 'Third Degree Terroristic Threats',
        sections = {
            {
                section = 'Section 1138',
                title = 'Third Degree Terroristic Threats',
                charges = {
                    {
                        code = 'CHG-1138',
                        title = 'Third Degree Terroristic Threats',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1140',
        title = 'Third Degree Vehicle Theft',
        sections = {
            {
                section = 'Section 1140',
                title = 'Third Degree Vehicle Theft',
                charges = {
                    {
                        code = 'CHG-1140',
                        title = 'Third Degree Vehicle Theft',
                        fine = "5000-15000",
                        jail = "1-5",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1141',
        title = 'First Degree Terrorism',
        sections = {
            {
                section = 'Section 1141',
                title = 'First Degree Terrorism',
                charges = {
                    {
                        code = 'CHG-1141',
                        title = 'First Degree Terrorism',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1143',
        title = 'Third Degree Aiding Escape',
        sections = {
            {
                section = 'Section 1143',
                title = 'Third Degree Aiding Escape',
                charges = {
                    {
                        code = 'CHG-1143',
                        title = 'Third Degree Aiding Escape',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1144',
        title = 'Attempted Aiding Escape',
        sections = {
            {
                section = 'Section 1144',
                title = 'Attempted Aiding Escape',
                charges = {
                    {
                        code = 'CHG-1144',
                        title = 'Attempted Aiding Escape',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1147',
        title = 'Attempted Witness Tampering',
        sections = {
            {
                section = 'Section 1147',
                title = 'Attempted Witness Tampering',
                charges = {
                    {
                        code = 'CHG-1147',
                        title = 'Attempted Witness Tampering',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1148',
        title = 'Third Degree Drug Possession',
        sections = {
            {
                section = 'Section 1148',
                title = 'Third Degree Drug Possession',
                charges = {
                    {
                        code = 'CHG-1148',
                        title = 'Third Degree Drug Possession',
                        fine = "5000-15000",
                        jail = "6-10",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1149',
        title = 'Attempted False Imprisonment',
        sections = {
            {
                section = 'Section 1149',
                title = 'Attempted False Imprisonment',
                charges = {
                    {
                        code = 'CHG-1149',
                        title = 'Attempted False Imprisonment',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1150',
        title = 'Conspiracy to Commit Illegal Firearm Possession',
        sections = {
            {
                section = 'Section 1150',
                title = 'Conspiracy to Commit Illegal Firearm Possession',
                charges = {
                    {
                        code = 'CHG-1150',
                        title = 'Conspiracy to Commit Illegal Firearm Possession',
                        fine = "5000-15000",
                        jail = "3-7",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1151',
        title = 'Second Degree Drug Possession',
        sections = {
            {
                section = 'Section 1151',
                title = 'Second Degree Drug Possession',
                charges = {
                    {
                        code = 'CHG-1151',
                        title = 'Second Degree Drug Possession',
                        fine = "5000-15000",
                        jail = "6-10",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1154',
        title = 'Attempted Possession of Stolen Property',
        sections = {
            {
                section = 'Section 1154',
                title = 'Attempted Possession of Stolen Property',
                charges = {
                    {
                        code = 'CHG-1154',
                        title = 'Attempted Possession of Stolen Property',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1155',
        title = 'Aggravated Racketeering',
        sections = {
            {
                section = 'Section 1155',
                title = 'Aggravated Racketeering',
                charges = {
                    {
                        code = 'CHG-1155',
                        title = 'Aggravated Racketeering',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1156',
        title = 'First Degree Possession of Counterfeit Currency',
        sections = {
            {
                section = 'Section 1156',
                title = 'First Degree Possession of Counterfeit Currency',
                charges = {
                    {
                        code = 'CHG-1156',
                        title = 'First Degree Possession of Counterfeit Currency',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1159',
        title = 'Attempted Bombing Public Infrastructure',
        sections = {
            {
                section = 'Section 1159',
                title = 'Attempted Bombing Public Infrastructure',
                charges = {
                    {
                        code = 'CHG-1159',
                        title = 'Attempted Bombing Public Infrastructure',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1161',
        title = 'First Degree Felony Evading Police',
        sections = {
            {
                section = 'Section 1161',
                title = 'First Degree Felony Evading Police',
                charges = {
                    {
                        code = 'CHG-1161',
                        title = 'First Degree Felony Evading Police',
                        fine = "500-1500",
                        jail = "3-7",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1162',
        title = 'Third Degree Illegal Importation of Weapons',
        sections = {
            {
                section = 'Section 1162',
                title = 'Third Degree Illegal Importation of Weapons',
                charges = {
                    {
                        code = 'CHG-1162',
                        title = 'Third Degree Illegal Importation of Weapons',
                        fine = "5000-15000",
                        jail = "3-7",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1164',
        title = 'Aggravated Burglary',
        sections = {
            {
                section = 'Section 1164',
                title = 'Aggravated Burglary',
                charges = {
                    {
                        code = 'CHG-1164',
                        title = 'Aggravated Burglary',
                        fine = "5000-15000",
                        jail = "6-10",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1166',
        title = 'Third Degree Aggravated Arson',
        sections = {
            {
                section = 'Section 1166',
                title = 'Third Degree Aggravated Arson',
                charges = {
                    {
                        code = 'CHG-1166',
                        title = 'Third Degree Aggravated Arson',
                        fine = "5000-15000",
                        jail = "4-8",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1167',
        title = 'First Degree Identity Fraud',
        sections = {
            {
                section = 'Section 1167',
                title = 'First Degree Identity Fraud',
                charges = {
                    {
                        code = 'CHG-1167',
                        title = 'First Degree Identity Fraud',
                        fine = "5000-15000",
                        jail = "1-5",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1168',
        title = 'Third Degree Fraud',
        sections = {
            {
                section = 'Section 1168',
                title = 'Third Degree Fraud',
                charges = {
                    {
                        code = 'CHG-1168',
                        title = 'Third Degree Fraud',
                        fine = "5000-15000",
                        jail = "1-5",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1169',
        title = 'First Degree Illegal Firearm Possession',
        sections = {
            {
                section = 'Section 1169',
                title = 'First Degree Illegal Firearm Possession',
                charges = {
                    {
                        code = 'CHG-1169',
                        title = 'First Degree Illegal Firearm Possession',
                        fine = "5000-15000",
                        jail = "3-7",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1171',
        title = 'Third Degree Racketeering',
        sections = {
            {
                section = 'Section 1171',
                title = 'Third Degree Racketeering',
                charges = {
                    {
                        code = 'CHG-1171',
                        title = 'Third Degree Racketeering',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1172',
        title = 'First Degree Weapons Trafficking',
        sections = {
            {
                section = 'Section 1172',
                title = 'First Degree Weapons Trafficking',
                charges = {
                    {
                        code = 'CHG-1172',
                        title = 'First Degree Weapons Trafficking',
                        fine = "5000-15000",
                        jail = "3-7",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1174',
        title = 'Aggravated Vehicle Theft',
        sections = {
            {
                section = 'Section 1174',
                title = 'Aggravated Vehicle Theft',
                charges = {
                    {
                        code = 'CHG-1174',
                        title = 'Aggravated Vehicle Theft',
                        fine = "5000-15000",
                        jail = "1-5",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1175',
        title = 'Third Degree Felony Evading Police',
        sections = {
            {
                section = 'Section 1175',
                title = 'Third Degree Felony Evading Police',
                charges = {
                    {
                        code = 'CHG-1175',
                        title = 'Third Degree Felony Evading Police',
                        fine = "500-1500",
                        jail = "3-7",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1176',
        title = 'Aggravated Aircraft Hijacking',
        sections = {
            {
                section = 'Section 1176',
                title = 'Aggravated Aircraft Hijacking',
                charges = {
                    {
                        code = 'CHG-1176',
                        title = 'Aggravated Aircraft Hijacking',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1177',
        title = 'Aggravated Grand Theft Auto',
        sections = {
            {
                section = 'Section 1177',
                title = 'Aggravated Grand Theft Auto',
                charges = {
                    {
                        code = 'CHG-1177',
                        title = 'Aggravated Grand Theft Auto',
                        fine = "5000-15000",
                        jail = "1-5",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1178',
        title = 'Third Degree Assault',
        sections = {
            {
                section = 'Section 1178',
                title = 'Third Degree Assault',
                charges = {
                    {
                        code = 'CHG-1178',
                        title = 'Third Degree Assault',
                        fine = "5000-15000",
                        jail = "4-8",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1182',
        title = 'First Degree Possession of Restricted Weapon',
        sections = {
            {
                section = 'Section 1182',
                title = 'First Degree Possession of Restricted Weapon',
                charges = {
                    {
                        code = 'CHG-1182',
                        title = 'First Degree Possession of Restricted Weapon',
                        fine = "5000-15000",
                        jail = "3-7",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1183',
        title = 'Conspiracy to Commit Illegal Importation of Weapons',
        sections = {
            {
                section = 'Section 1183',
                title = 'Conspiracy to Commit Illegal Importation of Weapons',
                charges = {
                    {
                        code = 'CHG-1183',
                        title = 'Conspiracy to Commit Illegal Importation of Weapons',
                        fine = "5000-15000",
                        jail = "3-7",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1184',
        title = 'Third Degree Assault on a Peace Officer',
        sections = {
            {
                section = 'Section 1184',
                title = 'Third Degree Assault on a Peace Officer',
                charges = {
                    {
                        code = 'CHG-1184',
                        title = 'Third Degree Assault on a Peace Officer',
                        fine = "5000-15000",
                        jail = "4-8",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1186',
        title = 'Second Degree Resisting Arrest',
        sections = {
            {
                section = 'Section 1186',
                title = 'Second Degree Resisting Arrest',
                charges = {
                    {
                        code = 'CHG-1186',
                        title = 'Second Degree Resisting Arrest',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1188',
        title = 'Attempted Escape from Custody',
        sections = {
            {
                section = 'Section 1188',
                title = 'Attempted Escape from Custody',
                charges = {
                    {
                        code = 'CHG-1188',
                        title = 'Attempted Escape from Custody',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1190',
        title = 'Conspiracy to Commit Identity Fraud',
        sections = {
            {
                section = 'Section 1190',
                title = 'Conspiracy to Commit Identity Fraud',
                charges = {
                    {
                        code = 'CHG-1190',
                        title = 'Conspiracy to Commit Identity Fraud',
                        fine = "5000-15000",
                        jail = "1-5",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1191',
        title = 'Conspiracy to Commit Assault on a Peace Officer',
        sections = {
            {
                section = 'Section 1191',
                title = 'Conspiracy to Commit Assault on a Peace Officer',
                charges = {
                    {
                        code = 'CHG-1191',
                        title = 'Conspiracy to Commit Assault on a Peace Officer',
                        fine = "5000-15000",
                        jail = "4-8",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1192',
        title = 'Aggravated Weapons Trafficking',
        sections = {
            {
                section = 'Section 1192',
                title = 'Aggravated Weapons Trafficking',
                charges = {
                    {
                        code = 'CHG-1192',
                        title = 'Aggravated Weapons Trafficking',
                        fine = "5000-15000",
                        jail = "3-7",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1193',
        title = 'Aggravated Bombing Public Infrastructure',
        sections = {
            {
                section = 'Section 1193',
                title = 'Aggravated Bombing Public Infrastructure',
                charges = {
                    {
                        code = 'CHG-1193',
                        title = 'Aggravated Bombing Public Infrastructure',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1194',
        title = 'Aggravated Sabotage of Infrastructure',
        sections = {
            {
                section = 'Section 1194',
                title = 'Aggravated Sabotage of Infrastructure',
                charges = {
                    {
                        code = 'CHG-1194',
                        title = 'Aggravated Sabotage of Infrastructure',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1195',
        title = 'First Degree Resisting Arrest',
        sections = {
            {
                section = 'Section 1195',
                title = 'First Degree Resisting Arrest',
                charges = {
                    {
                        code = 'CHG-1195',
                        title = 'First Degree Resisting Arrest',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1197',
        title = 'Aggravated Failure to Comply with Lawful Order',
        sections = {
            {
                section = 'Section 1197',
                title = 'Aggravated Failure to Comply with Lawful Order',
                charges = {
                    {
                        code = 'CHG-1197',
                        title = 'Aggravated Failure to Comply with Lawful Order',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1198',
        title = 'Conspiracy to Commit Distribution of Counterfeit Currency',
        sections = {
            {
                section = 'Section 1198',
                title = 'Conspiracy to Commit Distribution of Counterfeit Currency',
                charges = {
                    {
                        code = 'CHG-1198',
                        title = 'Conspiracy to Commit Distribution of Counterfeit Currency',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1199',
        title = 'First Degree Vehicle Theft',
        sections = {
            {
                section = 'Section 1199',
                title = 'First Degree Vehicle Theft',
                charges = {
                    {
                        code = 'CHG-1199',
                        title = 'First Degree Vehicle Theft',
                        fine = "5000-15000",
                        jail = "1-5",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1200',
        title = 'Attempted Assault on a Peace Officer',
        sections = {
            {
                section = 'Section 1200',
                title = 'Attempted Assault on a Peace Officer',
                charges = {
                    {
                        code = 'CHG-1200',
                        title = 'Attempted Assault on a Peace Officer',
                        fine = "5000-15000",
                        jail = "4-8",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1201',
        title = 'Second Degree Identity Fraud',
        sections = {
            {
                section = 'Section 1201',
                title = 'Second Degree Identity Fraud',
                charges = {
                    {
                        code = 'CHG-1201',
                        title = 'Second Degree Identity Fraud',
                        fine = "5000-15000",
                        jail = "1-5",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1203',
        title = 'Third Degree Armed Robbery',
        sections = {
            {
                section = 'Section 1203',
                title = 'Third Degree Armed Robbery',
                charges = {
                    {
                        code = 'CHG-1203',
                        title = 'Third Degree Armed Robbery',
                        fine = "5000-15000",
                        jail = "13-17",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1204',
        title = 'Aggravated Assault',
        sections = {
            {
                section = 'Section 1204',
                title = 'Aggravated Assault',
                charges = {
                    {
                        code = 'CHG-1204',
                        title = 'Aggravated Assault',
                        fine = "5000-15000",
                        jail = "4-8",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1207',
        title = 'Second Degree Sabotage of Infrastructure',
        sections = {
            {
                section = 'Section 1207',
                title = 'Second Degree Sabotage of Infrastructure',
                charges = {
                    {
                        code = 'CHG-1207',
                        title = 'Second Degree Sabotage of Infrastructure',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1208',
        title = 'Aggravated Reckless Endangerment',
        sections = {
            {
                section = 'Section 1208',
                title = 'Aggravated Reckless Endangerment',
                charges = {
                    {
                        code = 'CHG-1208',
                        title = 'Aggravated Reckless Endangerment',
                        fine = "500-1500",
                        jail = "2-6",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1209',
        title = 'Conspiracy to Commit Drug Trafficking',
        sections = {
            {
                section = 'Section 1209',
                title = 'Conspiracy to Commit Drug Trafficking',
                charges = {
                    {
                        code = 'CHG-1209',
                        title = 'Conspiracy to Commit Drug Trafficking',
                        fine = "5000-15000",
                        jail = "6-10",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1210',
        title = 'Conspiracy to Commit Reckless Endangerment',
        sections = {
            {
                section = 'Section 1210',
                title = 'Conspiracy to Commit Reckless Endangerment',
                charges = {
                    {
                        code = 'CHG-1210',
                        title = 'Conspiracy to Commit Reckless Endangerment',
                        fine = "500-1500",
                        jail = "2-6",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1212',
        title = 'Conspiracy to Commit Fraud',
        sections = {
            {
                section = 'Section 1212',
                title = 'Conspiracy to Commit Fraud',
                charges = {
                    {
                        code = 'CHG-1212',
                        title = 'Conspiracy to Commit Fraud',
                        fine = "5000-15000",
                        jail = "1-5",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1216',
        title = 'Aggravated Armed Robbery',
        sections = {
            {
                section = 'Section 1216',
                title = 'Aggravated Armed Robbery',
                charges = {
                    {
                        code = 'CHG-1216',
                        title = 'Aggravated Armed Robbery',
                        fine = "5000-15000",
                        jail = "13-17",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1217',
        title = 'Conspiracy to Commit Interference with Aircraft Operations',
        sections = {
            {
                section = 'Section 1217',
                title = 'Conspiracy to Commit Interference with Aircraft Operations',
                charges = {
                    {
                        code = 'CHG-1217',
                        title = 'Conspiracy to Commit Interference with Aircraft Operations',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1218',
        title = 'Attempted Drug Possession',
        sections = {
            {
                section = 'Section 1218',
                title = 'Attempted Drug Possession',
                charges = {
                    {
                        code = 'CHG-1218',
                        title = 'Attempted Drug Possession',
                        fine = "5000-15000",
                        jail = "6-10",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1219',
        title = 'Conspiracy to Commit Blackmail',
        sections = {
            {
                section = 'Section 1219',
                title = 'Conspiracy to Commit Blackmail',
                charges = {
                    {
                        code = 'CHG-1219',
                        title = 'Conspiracy to Commit Blackmail',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1220',
        title = 'Attempted Bank Fraud',
        sections = {
            {
                section = 'Section 1220',
                title = 'Attempted Bank Fraud',
                charges = {
                    {
                        code = 'CHG-1220',
                        title = 'Attempted Bank Fraud',
                        fine = "5000-15000",
                        jail = "1-5",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1225',
        title = 'Aggravated Money Laundering',
        sections = {
            {
                section = 'Section 1225',
                title = 'Aggravated Money Laundering',
                charges = {
                    {
                        code = 'CHG-1225',
                        title = 'Aggravated Money Laundering',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1226',
        title = 'Third Degree Criminal Mischief',
        sections = {
            {
                section = 'Section 1226',
                title = 'Third Degree Criminal Mischief',
                charges = {
                    {
                        code = 'CHG-1226',
                        title = 'Third Degree Criminal Mischief',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1228',
        title = 'First Degree Counterfeiting Currency',
        sections = {
            {
                section = 'Section 1228',
                title = 'First Degree Counterfeiting Currency',
                charges = {
                    {
                        code = 'CHG-1228',
                        title = 'First Degree Counterfeiting Currency',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1230',
        title = 'Attempted Failure to Comply with Lawful Order',
        sections = {
            {
                section = 'Section 1230',
                title = 'Attempted Failure to Comply with Lawful Order',
                charges = {
                    {
                        code = 'CHG-1230',
                        title = 'Attempted Failure to Comply with Lawful Order',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1231',
        title = 'Attempted Assault',
        sections = {
            {
                section = 'Section 1231',
                title = 'Attempted Assault',
                charges = {
                    {
                        code = 'CHG-1231',
                        title = 'Attempted Assault',
                        fine = "5000-15000",
                        jail = "4-8",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1232',
        title = 'Third Degree Interference with Aircraft Operations',
        sections = {
            {
                section = 'Section 1232',
                title = 'Third Degree Interference with Aircraft Operations',
                charges = {
                    {
                        code = 'CHG-1232',
                        title = 'Third Degree Interference with Aircraft Operations',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1233',
        title = 'Conspiracy to Commit Smuggling Controlled Substances',
        sections = {
            {
                section = 'Section 1233',
                title = 'Conspiracy to Commit Smuggling Controlled Substances',
                charges = {
                    {
                        code = 'CHG-1233',
                        title = 'Conspiracy to Commit Smuggling Controlled Substances',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1235',
        title = 'First Degree Conspiracy to Commit Felony',
        sections = {
            {
                section = 'Section 1235',
                title = 'First Degree Conspiracy to Commit Felony',
                charges = {
                    {
                        code = 'CHG-1235',
                        title = 'First Degree Conspiracy to Commit Felony',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1236',
        title = 'Aggravated Use of Weapon in Commission of a Felony',
        sections = {
            {
                section = 'Section 1236',
                title = 'Aggravated Use of Weapon in Commission of a Felony',
                charges = {
                    {
                        code = 'CHG-1236',
                        title = 'Aggravated Use of Weapon in Commission of a Felony',
                        fine = "5000-15000",
                        jail = "3-7",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1237',
        title = 'Conspiracy to Commit Resisting Arrest',
        sections = {
            {
                section = 'Section 1237',
                title = 'Conspiracy to Commit Resisting Arrest',
                charges = {
                    {
                        code = 'CHG-1237',
                        title = 'Conspiracy to Commit Resisting Arrest',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1238',
        title = 'First Degree Corruption',
        sections = {
            {
                section = 'Section 1238',
                title = 'First Degree Corruption',
                charges = {
                    {
                        code = 'CHG-1238',
                        title = 'First Degree Corruption',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1240',
        title = 'Third Degree Attempted Murder',
        sections = {
            {
                section = 'Section 1240',
                title = 'Third Degree Attempted Murder',
                charges = {
                    {
                        code = 'CHG-1240',
                        title = 'Third Degree Attempted Murder',
                        fine = "500-1500",
                        jail = "23-27",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1244',
        title = 'First Degree Terroristic Threats',
        sections = {
            {
                section = 'Section 1244',
                title = 'First Degree Terroristic Threats',
                charges = {
                    {
                        code = 'CHG-1244',
                        title = 'First Degree Terroristic Threats',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1245',
        title = 'Second Degree Assault',
        sections = {
            {
                section = 'Section 1245',
                title = 'Second Degree Assault',
                charges = {
                    {
                        code = 'CHG-1245',
                        title = 'Second Degree Assault',
                        fine = "5000-15000",
                        jail = "4-8",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1246',
        title = 'Attempted Vehicle Theft',
        sections = {
            {
                section = 'Section 1246',
                title = 'Attempted Vehicle Theft',
                charges = {
                    {
                        code = 'CHG-1246',
                        title = 'Attempted Vehicle Theft',
                        fine = "5000-15000",
                        jail = "1-5",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1247',
        title = 'Aggravated Vandalism',
        sections = {
            {
                section = 'Section 1247',
                title = 'Aggravated Vandalism',
                charges = {
                    {
                        code = 'CHG-1247',
                        title = 'Aggravated Vandalism',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1249',
        title = 'Attempted Destruction of Government Property',
        sections = {
            {
                section = 'Section 1249',
                title = 'Attempted Destruction of Government Property',
                charges = {
                    {
                        code = 'CHG-1249',
                        title = 'Attempted Destruction of Government Property',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1252',
        title = 'Conspiracy to Commit Money Laundering',
        sections = {
            {
                section = 'Section 1252',
                title = 'Conspiracy to Commit Money Laundering',
                charges = {
                    {
                        code = 'CHG-1252',
                        title = 'Conspiracy to Commit Money Laundering',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1253',
        title = 'Conspiracy to Commit Assault',
        sections = {
            {
                section = 'Section 1253',
                title = 'Conspiracy to Commit Assault',
                charges = {
                    {
                        code = 'CHG-1253',
                        title = 'Conspiracy to Commit Assault',
                        fine = "5000-15000",
                        jail = "4-8",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1254',
        title = 'Third Degree Obstruction of Justice',
        sections = {
            {
                section = 'Section 1254',
                title = 'Third Degree Obstruction of Justice',
                charges = {
                    {
                        code = 'CHG-1254',
                        title = 'Third Degree Obstruction of Justice',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1255',
        title = 'First Degree Obstruction of Justice',
        sections = {
            {
                section = 'Section 1255',
                title = 'First Degree Obstruction of Justice',
                charges = {
                    {
                        code = 'CHG-1255',
                        title = 'First Degree Obstruction of Justice',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1257',
        title = 'Second Degree False Imprisonment',
        sections = {
            {
                section = 'Section 1257',
                title = 'Second Degree False Imprisonment',
                charges = {
                    {
                        code = 'CHG-1257',
                        title = 'Second Degree False Imprisonment',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1259',
        title = 'Aggravated Aggravated Assault',
        sections = {
            {
                section = 'Section 1259',
                title = 'Aggravated Aggravated Assault',
                charges = {
                    {
                        code = 'CHG-1259',
                        title = 'Aggravated Aggravated Assault',
                        fine = "5000-15000",
                        jail = "4-8",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1263',
        title = 'First Degree Destruction of Government Property',
        sections = {
            {
                section = 'Section 1263',
                title = 'First Degree Destruction of Government Property',
                charges = {
                    {
                        code = 'CHG-1263',
                        title = 'First Degree Destruction of Government Property',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1266',
        title = 'Aggravated Bank Fraud',
        sections = {
            {
                section = 'Section 1266',
                title = 'Aggravated Bank Fraud',
                charges = {
                    {
                        code = 'CHG-1266',
                        title = 'Aggravated Bank Fraud',
                        fine = "5000-15000",
                        jail = "1-5",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1271',
        title = 'Third Degree Use of Weapon in Commission of a Felony',
        sections = {
            {
                section = 'Section 1271',
                title = 'Third Degree Use of Weapon in Commission of a Felony',
                charges = {
                    {
                        code = 'CHG-1271',
                        title = 'Third Degree Use of Weapon in Commission of a Felony',
                        fine = "5000-15000",
                        jail = "3-7",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1272',
        title = 'Attempted Bank Robbery',
        sections = {
            {
                section = 'Section 1272',
                title = 'Attempted Bank Robbery',
                charges = {
                    {
                        code = 'CHG-1272',
                        title = 'Attempted Bank Robbery',
                        fine = "5000-15000",
                        jail = "13-17",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1273',
        title = 'Attempted Gang Activity',
        sections = {
            {
                section = 'Section 1273',
                title = 'Attempted Gang Activity',
                charges = {
                    {
                        code = 'CHG-1273',
                        title = 'Attempted Gang Activity',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    

       
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1286',
        title = 'Aggravated Illegal Discharge of a Firearm',
        sections = {
            {
                section = 'Section 1286',
                title = 'Aggravated Illegal Discharge of a Firearm',
                charges = {
                    {
                        code = 'CHG-1286',
                        title = 'Aggravated Illegal Discharge of a Firearm',
                        fine = "5000-15000",
                        jail = "3-7",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1287',
        title = 'First Degree Murder',
        sections = {
            {
                section = 'Section 1287',
                title = 'First Degree Murder',
                charges = {
                    {
                        code = 'CHG-1287',
                        title = 'First Degree Murder',
                        fine = "5000-15000",
                        jail = "23-27",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1288',
        title = 'First Degree Aiding Escape',
        sections = {
            {
                section = 'Section 1288',
                title = 'First Degree Aiding Escape',
                charges = {
                    {
                        code = 'CHG-1288',
                        title = 'First Degree Aiding Escape',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1290',
        title = 'First Degree Aggravated Assault',
        sections = {
            {
                section = 'Section 1290',
                title = 'First Degree Aggravated Assault',
                charges = {
                    {
                        code = 'CHG-1290',
                        title = 'First Degree Aggravated Assault',
                        fine = "5000-15000",
                        jail = "4-8",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1293',
        title = 'Conspiracy to Commit Vandalism',
        sections = {
            {
                section = 'Section 1293',
                title = 'Conspiracy to Commit Vandalism',
                charges = {
                    {
                        code = 'CHG-1293',
                        title = 'Conspiracy to Commit Vandalism',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1294',
        title = 'Second Degree Arson',
        sections = {
            {
                section = 'Section 1294',
                title = 'Second Degree Arson',
                charges = {
                    {
                        code = 'CHG-1294',
                        title = 'Second Degree Arson',
                        fine = "5000-15000",
                        jail = "4-8",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1295',
        title = 'Conspiracy to Commit Manslaughter',
        sections = {
            {
                section = 'Section 1295',
                title = 'Conspiracy to Commit Manslaughter',
                charges = {
                    {
                        code = 'CHG-1295',
                        title = 'Conspiracy to Commit Manslaughter',
                        fine = "5000-15000",
                        jail = "4-8",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1297',
        title = 'Aggravated Destruction of Government Property',
        sections = {
            {
                section = 'Section 1297',
                title = 'Aggravated Destruction of Government Property',
                charges = {
                    {
                        code = 'CHG-1297',
                        title = 'Aggravated Destruction of Government Property',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1303',
        title = 'First Degree Bribery of Public Official',
        sections = {
            {
                section = 'Section 1303',
                title = 'First Degree Bribery of Public Official',
                charges = {
                    {
                        code = 'CHG-1303',
                        title = 'First Degree Bribery of Public Official',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1305',
        title = 'Attempted Drug Manufacturing',
        sections = {
            {
                section = 'Section 1305',
                title = 'Attempted Drug Manufacturing',
                charges = {
                    {
                        code = 'CHG-1305',
                        title = 'Attempted Drug Manufacturing',
                        fine = "5000-15000",
                        jail = "6-10",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1306',
        title = 'Third Degree Extortion',
        sections = {
            {
                section = 'Section 1306',
                title = 'Third Degree Extortion',
                charges = {
                    {
                        code = 'CHG-1306',
                        title = 'Third Degree Extortion',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1308',
        title = 'Second Degree Possession of Restricted Weapon',
        sections = {
            {
                section = 'Section 1308',
                title = 'Second Degree Possession of Restricted Weapon',
                charges = {
                    {
                        code = 'CHG-1308',
                        title = 'Second Degree Possession of Restricted Weapon',
                        fine = "5000-15000",
                        jail = "3-7",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1309',
        title = 'Second Degree Possession of Stolen Property',
        sections = {
            {
                section = 'Section 1309',
                title = 'Second Degree Possession of Stolen Property',
                charges = {
                    {
                        code = 'CHG-1309',
                        title = 'Second Degree Possession of Stolen Property',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1312',
        title = 'Attempted Wire Fraud',
        sections = {
            {
                section = 'Section 1312',
                title = 'Attempted Wire Fraud',
                charges = {
                    {
                        code = 'CHG-1312',
                        title = 'Attempted Wire Fraud',
                        fine = "5000-15000",
                        jail = "1-5",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1313',
        title = 'Aggravated Felony Evading Police',
        sections = {
            {
                section = 'Section 1313',
                title = 'Aggravated Felony Evading Police',
                charges = {
                    {
                        code = 'CHG-1313',
                        title = 'Aggravated Felony Evading Police',
                        fine = "500-1500",
                        jail = "3-7",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    



                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1315',
        title = 'Conspiracy to Commit Possession of Explosives',
        sections = {
            {
                section = 'Section 1315',
                title = 'Conspiracy to Commit Possession of Explosives',
                charges = {
                    {
                        code = 'CHG-1315',
                        title = 'Conspiracy to Commit Possession of Explosives',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1316',
        title = 'First Degree Illegal Importation of Weapons',
        sections = {
            {
                section = 'Section 1316',
                title = 'First Degree Illegal Importation of Weapons',
                charges = {
                    {
                        code = 'CHG-1316',
                        title = 'First Degree Illegal Importation of Weapons',
                        fine = "5000-15000",
                        jail = "3-7",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1319',
        title = 'First Degree Use of Explosive Device',
        sections = {
            {
                section = 'Section 1319',
                title = 'First Degree Use of Explosive Device',
                charges = {
                    {
                        code = 'CHG-1319',
                        title = 'First Degree Use of Explosive Device',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1321',
        title = 'Aggravated Possession of Counterfeit Currency',
        sections = {
            {
                section = 'Section 1321',
                title = 'Aggravated Possession of Counterfeit Currency',
                charges = {
                    {
                        code = 'CHG-1321',
                        title = 'Aggravated Possession of Counterfeit Currency',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1322',
        title = 'Second Degree Distribution of Counterfeit Currency',
        sections = {
            {
                section = 'Section 1322',
                title = 'Second Degree Distribution of Counterfeit Currency',
                charges = {
                    {
                        code = 'CHG-1322',
                        title = 'Second Degree Distribution of Counterfeit Currency',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1324',
        title = 'Third Degree Drive-by Shooting',
        sections = {
            {
                section = 'Section 1324',
                title = 'Third Degree Drive-by Shooting',
                charges = {
                    {
                        code = 'CHG-1324',
                        title = 'Third Degree Drive-by Shooting',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1325',
        title = 'Second Degree Blackmail',
        sections = {
            {
                section = 'Section 1325',
                title = 'Second Degree Blackmail',
                charges = {
                    {
                        code = 'CHG-1325',
                        title = 'Second Degree Blackmail',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1327',
        title = 'Third Degree Smuggling Controlled Substances',
        sections = {
            {
                section = 'Section 1327',
                title = 'Third Degree Smuggling Controlled Substances',
                charges = {
                    {
                        code = 'CHG-1327',
                        title = 'Third Degree Smuggling Controlled Substances',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1331',
        title = 'Second Degree Conspiracy to Commit Felony',
        sections = {
            {
                section = 'Section 1331',
                title = 'Second Degree Conspiracy to Commit Felony',
                charges = {
                    {
                        code = 'CHG-1331',
                        title = 'Second Degree Conspiracy to Commit Felony',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1334',
        title = 'Third Degree Vandalism',
        sections = {
            {
                section = 'Section 1334',
                title = 'Third Degree Vandalism',
                charges = {
                    {
                        code = 'CHG-1334',
                        title = 'Third Degree Vandalism',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1339',
        title = 'Conspiracy to Commit Illegal Discharge of a Firearm',
        sections = {
            {
                section = 'Section 1339',
                title = 'Conspiracy to Commit Illegal Discharge of a Firearm',
                charges = {
                    {
                        code = 'CHG-1339',
                        title = 'Conspiracy to Commit Illegal Discharge of a Firearm',
                        fine = "5000-15000",
                        jail = "3-7",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1342',
        title = 'Attempted Drive-by Shooting',
        sections = {
            {
                section = 'Section 1342',
                title = 'Attempted Drive-by Shooting',
                charges = {
                    {
                        code = 'CHG-1342',
                        title = 'Attempted Drive-by Shooting',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1343',
        title = 'Aggravated Use of Explosive Device',
        sections = {
            {
                section = 'Section 1343',
                title = 'Aggravated Use of Explosive Device',
                charges = {
                    {
                        code = 'CHG-1343',
                        title = 'Aggravated Use of Explosive Device',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1344',
        title = 'First Degree Possession of Explosives',
        sections = {
            {
                section = 'Section 1344',
                title = 'First Degree Possession of Explosives',
                charges = {
                    {
                        code = 'CHG-1344',
                        title = 'First Degree Possession of Explosives',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1345',
        title = 'Aggravated Drug Manufacturing',
        sections = {
            {
                section = 'Section 1345',
                title = 'Aggravated Drug Manufacturing',
                charges = {
                    {
                        code = 'CHG-1345',
                        title = 'Aggravated Drug Manufacturing',
                        fine = "5000-15000",
                        jail = "6-10",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1354',
        title = 'Aggravated Illegal Firearm Possession',
        sections = {
            {
                section = 'Section 1354',
                title = 'Aggravated Illegal Firearm Possession',
                charges = {
                    {
                        code = 'CHG-1354',
                        title = 'Aggravated Illegal Firearm Possession',
                        fine = "5000-15000",
                        jail = "3-7",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1356',
        title = 'Aggravated Arson',
        sections = {
            {
                section = 'Section 1356',
                title = 'Aggravated Arson',
                charges = {
                    {
                        code = 'CHG-1356',
                        title = 'Aggravated Arson',
                        fine = "5000-15000",
                        jail = "4-8",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1358',
        title = 'First Degree Extortion',
        sections = {
            {
                section = 'Section 1358',
                title = 'First Degree Extortion',
                charges = {
                    {
                        code = 'CHG-1358',
                        title = 'First Degree Extortion',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1359',
        title = 'First Degree Escape from Custody',
        sections = {
            {
                section = 'Section 1359',
                title = 'First Degree Escape from Custody',
                charges = {
                    {
                        code = 'CHG-1359',
                        title = 'First Degree Escape from Custody',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1360',
        title = 'Third Degree False Imprisonment',
        sections = {
            {
                section = 'Section 1360',
                title = 'Third Degree False Imprisonment',
                charges = {
                    {
                        code = 'CHG-1360',
                        title = 'Third Degree False Imprisonment',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1362',
        title = 'Second Degree Racketeering',
        sections = {
            {
                section = 'Section 1362',
                title = 'Second Degree Racketeering',
                charges = {
                    {
                        code = 'CHG-1362',
                        title = 'Second Degree Racketeering',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1363',
        title = 'Second Degree Wire Fraud',
        sections = {
            {
                section = 'Section 1363',
                title = 'Second Degree Wire Fraud',
                charges = {
                    {
                        code = 'CHG-1363',
                        title = 'Second Degree Wire Fraud',
                        fine = "5000-15000",
                        jail = "1-5",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1364',
        title = 'Aggravated Bank Robbery',
        sections = {
            {
                section = 'Section 1364',
                title = 'Aggravated Bank Robbery',
                charges = {
                    {
                        code = 'CHG-1364',
                        title = 'Aggravated Bank Robbery',
                        fine = "5000-15000",
                        jail = "13-17",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1366',
        title = 'First Degree Armed Robbery',
        sections = {
            {
                section = 'Section 1366',
                title = 'First Degree Armed Robbery',
                charges = {
                    {
                        code = 'CHG-1366',
                        title = 'First Degree Armed Robbery',
                        fine = "5000-15000",
                        jail = "13-17",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1371',
        title = 'Second Degree Drug Distribution',
        sections = {
            {
                section = 'Section 1371',
                title = 'Second Degree Drug Distribution',
                charges = {
                    {
                        code = 'CHG-1371',
                        title = 'Second Degree Drug Distribution',
                        fine = "5000-15000",
                        jail = "6-10",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1372',
        title = 'First Degree Attempted Murder',
        sections = {
            {
                section = 'Section 1372',
                title = 'First Degree Attempted Murder',
                charges = {
                    {
                        code = 'CHG-1372',
                        title = 'First Degree Attempted Murder',
                        fine = "500-1500",
                        jail = "23-27",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1373',
        title = 'Second Degree Possession of Explosives',
        sections = {
            {
                section = 'Section 1373',
                title = 'Second Degree Possession of Explosives',
                charges = {
                    {
                        code = 'CHG-1373',
                        title = 'Second Degree Possession of Explosives',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1374',
        title = 'Conspiracy to Commit Counterfeiting Currency',
        sections = {
            {
                section = 'Section 1374',
                title = 'Conspiracy to Commit Counterfeiting Currency',
                charges = {
                    {
                        code = 'CHG-1374',
                        title = 'Conspiracy to Commit Counterfeiting Currency',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1376',
        title = 'Attempted Arson',
        sections = {
            {
                section = 'Section 1376',
                title = 'Attempted Arson',
                charges = {
                    {
                        code = 'CHG-1376',
                        title = 'Attempted Arson',
                        fine = "5000-15000",
                        jail = "4-8",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1380',
        title = 'Aggravated Kidnapping',
        sections = {
            {
                section = 'Section 1380',
                title = 'Aggravated Kidnapping',
                charges = {
                    {
                        code = 'CHG-1380',
                        title = 'Aggravated Kidnapping',
                        fine = "5000-15000",
                        jail = "10-14",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1381',
        title = 'Second Degree Reckless Driving',
        sections = {
            {
                section = 'Section 1381',
                title = 'Second Degree Reckless Driving',
                charges = {
                    {
                        code = 'CHG-1381',
                        title = 'Second Degree Reckless Driving',
                        fine = "500-1500",
                        jail = "2-6",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1388',
        title = 'Conspiracy to Commit Possession of Restricted Weapon',
        sections = {
            {
                section = 'Section 1388',
                title = 'Conspiracy to Commit Possession of Restricted Weapon',
                charges = {
                    {
                        code = 'CHG-1388',
                        title = 'Conspiracy to Commit Possession of Restricted Weapon',
                        fine = "5000-15000",
                        jail = "3-7",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1392',
        title = 'Conspiracy to Commit Criminal Mischief',
        sections = {
            {
                section = 'Section 1392',
                title = 'Conspiracy to Commit Criminal Mischief',
                charges = {
                    {
                        code = 'CHG-1392',
                        title = 'Conspiracy to Commit Criminal Mischief',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1394',
        title = 'Attempted Reckless Endangerment',
        sections = {
            {
                section = 'Section 1394',
                title = 'Attempted Reckless Endangerment',
                charges = {
                    {
                        code = 'CHG-1394',
                        title = 'Attempted Reckless Endangerment',
                        fine = "500-1500",
                        jail = "2-6",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1401',
        title = 'Conspiracy to Commit Failure to Comply with Lawful Order',
        sections = {
            {
                section = 'Section 1401',
                title = 'Conspiracy to Commit Failure to Comply with Lawful Order',
                charges = {
                    {
                        code = 'CHG-1401',
                        title = 'Conspiracy to Commit Failure to Comply with Lawful Order',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1402',
        title = 'Second Degree Reckless Endangerment',
        sections = {
            {
                section = 'Section 1402',
                title = 'Second Degree Reckless Endangerment',
                charges = {
                    {
                        code = 'CHG-1402',
                        title = 'Second Degree Reckless Endangerment',
                        fine = "500-1500",
                        jail = "2-6",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1403',
        title = 'Second Degree Assault on a Peace Officer',
        sections = {
            {
                section = 'Section 1403',
                title = 'Second Degree Assault on a Peace Officer',
                charges = {
                    {
                        code = 'CHG-1403',
                        title = 'Second Degree Assault on a Peace Officer',
                        fine = "5000-15000",
                        jail = "4-8",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1404',
        title = 'Attempted Grand Theft Auto',
        sections = {
            {
                section = 'Section 1404',
                title = 'Attempted Grand Theft Auto',
                charges = {
                    {
                        code = 'CHG-1404',
                        title = 'Attempted Grand Theft Auto',
                        fine = "5000-15000",
                        jail = "1-5",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1405',
        title = 'Aggravated Drug Trafficking',
        sections = {
            {
                section = 'Section 1405',
                title = 'Aggravated Drug Trafficking',
                charges = {
                    {
                        code = 'CHG-1405',
                        title = 'Aggravated Drug Trafficking',
                        fine = "5000-15000",
                        jail = "6-10",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1407',
        title = 'Attempted Aircraft Hijacking',
        sections = {
            {
                section = 'Section 1407',
                title = 'Attempted Aircraft Hijacking',
                charges = {
                    {
                        code = 'CHG-1407',
                        title = 'Attempted Aircraft Hijacking',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1409',
        title = 'Third Degree Murder',
        sections = {
            {
                section = 'Section 1409',
                title = 'Third Degree Murder',
                charges = {
                    {
                        code = 'CHG-1409',
                        title = 'Third Degree Murder',
                        fine = "500-1500",
                        jail = "23-27",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1411',
        title = 'Second Degree Armed Robbery',
        sections = {
            {
                section = 'Section 1411',
                title = 'Second Degree Armed Robbery',
                charges = {
                    {
                        code = 'CHG-1411',
                        title = 'Second Degree Armed Robbery',
                        fine = "5000-15000",
                        jail = "13-17",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1412',
        title = 'Second Degree Felony Evading Police',
        sections = {
            {
                section = 'Section 1412',
                title = 'Second Degree Felony Evading Police',
                charges = {
                    {
                        code = 'CHG-1412',
                        title = 'Second Degree Felony Evading Police',
                        fine = "500-1500",
                        jail = "3-7",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1418',
        title = 'Attempted Possession of Explosives',
        sections = {
            {
                section = 'Section 1418',
                title = 'Attempted Possession of Explosives',
                charges = {
                    {
                        code = 'CHG-1418',
                        title = 'Attempted Possession of Explosives',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1419',
        title = 'Conspiracy to Commit False Imprisonment',
        sections = {
            {
                section = 'Section 1419',
                title = 'Conspiracy to Commit False Imprisonment',
                charges = {
                    {
                        code = 'CHG-1419',
                        title = 'Conspiracy to Commit False Imprisonment',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1420',
        title = 'Second Degree Vehicle Theft',
        sections = {
            {
                section = 'Section 1420',
                title = 'Second Degree Vehicle Theft',
                charges = {
                    {
                        code = 'CHG-1420',
                        title = 'Second Degree Vehicle Theft',
                        fine = "5000-15000",
                        jail = "1-5",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1422',
        title = 'Attempted Interference with Aircraft Operations',
        sections = {
            {
                section = 'Section 1422',
                title = 'Attempted Interference with Aircraft Operations',
                charges = {
                    {
                        code = 'CHG-1422',
                        title = 'Attempted Interference with Aircraft Operations',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1423',
        title = 'Conspiracy to Commit Bank Robbery',
        sections = {
            {
                section = 'Section 1423',
                title = 'Conspiracy to Commit Bank Robbery',
                charges = {
                    {
                        code = 'CHG-1423',
                        title = 'Conspiracy to Commit Bank Robbery',
                        fine = "5000-15000",
                        jail = "13-17",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1427',
        title = 'Second Degree Smuggling Controlled Substances',
        sections = {
            {
                section = 'Section 1427',
                title = 'Second Degree Smuggling Controlled Substances',
                charges = {
                    {
                        code = 'CHG-1427',
                        title = 'Second Degree Smuggling Controlled Substances',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1429',
        title = 'Aggravated Possession of Stolen Property',
        sections = {
            {
                section = 'Section 1429',
                title = 'Aggravated Possession of Stolen Property',
                charges = {
                    {
                        code = 'CHG-1429',
                        title = 'Aggravated Possession of Stolen Property',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1434',
        title = 'Aggravated Counterfeiting Currency',
        sections = {
            {
                section = 'Section 1434',
                title = 'Aggravated Counterfeiting Currency',
                charges = {
                    {
                        code = 'CHG-1434',
                        title = 'Aggravated Counterfeiting Currency',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1437',
        title = 'Second Degree Extortion',
        sections = {
            {
                section = 'Section 1437',
                title = 'Second Degree Extortion',
                charges = {
                    {
                        code = 'CHG-1437',
                        title = 'Second Degree Extortion',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1438',
        title = 'First Degree Bank Robbery',
        sections = {
            {
                section = 'Section 1438',
                title = 'First Degree Bank Robbery',
                charges = {
                    {
                        code = 'CHG-1438',
                        title = 'First Degree Bank Robbery',
                        fine = "5000-15000",
                        jail = "13-17",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1441',
        title = 'Attempted Use of Weapon in Commission of a Felony',
        sections = {
            {
                section = 'Section 1441',
                title = 'Attempted Use of Weapon in Commission of a Felony',
                charges = {
                    {
                        code = 'CHG-1441',
                        title = 'Attempted Use of Weapon in Commission of a Felony',
                        fine = "5000-15000",
                        jail = "3-7",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1444',
        title = 'Third Degree Gang Activity',
        sections = {
            {
                section = 'Section 1444',
                title = 'Third Degree Gang Activity',
                charges = {
                    {
                        code = 'CHG-1444',
                        title = 'Third Degree Gang Activity',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1450',
        title = 'Aggravated Aiding Escape',
        sections = {
            {
                section = 'Section 1450',
                title = 'Aggravated Aiding Escape',
                charges = {
                    {
                        code = 'CHG-1450',
                        title = 'Aggravated Aiding Escape',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1451',
        title = 'Second Degree Use of Weapon in Commission of a Felony',
        sections = {
            {
                section = 'Section 1451',
                title = 'Second Degree Use of Weapon in Commission of a Felony',
                charges = {
                    {
                        code = 'CHG-1451',
                        title = 'Second Degree Use of Weapon in Commission of a Felony',
                        fine = "5000-15000",
                        jail = "3-7",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1454',
        title = 'Attempted Smuggling Controlled Substances',
        sections = {
            {
                section = 'Section 1454',
                title = 'Attempted Smuggling Controlled Substances',
                charges = {
                    {
                        code = 'CHG-1454',
                        title = 'Attempted Smuggling Controlled Substances',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1455',
        title = 'Aggravated Terroristic Threats',
        sections = {
            {
                section = 'Section 1455',
                title = 'Aggravated Terroristic Threats',
                charges = {
                    {
                        code = 'CHG-1455',
                        title = 'Aggravated Terroristic Threats',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1456',
        title = 'Third Degree Possession of Restricted Weapon',
        sections = {
            {
                section = 'Section 1456',
                title = 'Third Degree Possession of Restricted Weapon',
                charges = {
                    {
                        code = 'CHG-1456',
                        title = 'Third Degree Possession of Restricted Weapon',
                        fine = "5000-15000",
                        jail = "3-7",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1457',
        title = 'Conspiracy to Commit Witness Tampering',
        sections = {
            {
                section = 'Section 1457',
                title = 'Conspiracy to Commit Witness Tampering',
                charges = {
                    {
                        code = 'CHG-1457',
                        title = 'Conspiracy to Commit Witness Tampering',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1458',
        title = 'Second Degree Aggravated Assault',
        sections = {
            {
                section = 'Section 1458',
                title = 'Second Degree Aggravated Assault',
                charges = {
                    {
                        code = 'CHG-1458',
                        title = 'Second Degree Aggravated Assault',
                        fine = "5000-15000",
                        jail = "4-8",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1462',
        title = 'First Degree Illegal Discharge of a Firearm',
        sections = {
            {
                section = 'Section 1462',
                title = 'First Degree Illegal Discharge of a Firearm',
                charges = {
                    {
                        code = 'CHG-1462',
                        title = 'First Degree Illegal Discharge of a Firearm',
                        fine = "5000-15000",
                        jail = "3-7",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1468',
        title = 'Third Degree Conspiracy to Commit Felony',
        sections = {
            {
                section = 'Section 1468',
                title = 'Third Degree Conspiracy to Commit Felony',
                charges = {
                    {
                        code = 'CHG-1468',
                        title = 'Third Degree Conspiracy to Commit Felony',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1470',
        title = 'Aggravated Criminal Mischief',
        sections = {
            {
                section = 'Section 1470',
                title = 'Aggravated Criminal Mischief',
                charges = {
                    {
                        code = 'CHG-1470',
                        title = 'Aggravated Criminal Mischief',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1472',
        title = 'First Degree Drug Distribution',
        sections = {
            {
                section = 'Section 1472',
                title = 'First Degree Drug Distribution',
                charges = {
                    {
                        code = 'CHG-1472',
                        title = 'Third Degree Drug Distribution',
                        fine = "5000-15000",
                        jail = "6-10",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1474',
        title = 'Third Degree Destruction of Government Property',
        sections = {
            {
                section = 'Section 1474',
                title = 'Third Degree Destruction of Government Property',
                charges = {
                    {
                        code = 'CHG-1474',
                        title = 'Third Degree Destruction of Government Property',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1479',
        title = 'First Degree Manslaughter',
        sections = {
            {
                section = 'Section 1479',
                title = 'First Degree Manslaughter',
                charges = {
                    {
                        code = 'CHG-1479',
                        title = 'First Degree Manslaughter',
                        fine = "5000-15000",
                        jail = "4-8",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1487',
        title = 'Second Degree Destruction of Government Property',
        sections = {
            {
                section = 'Section 1487',
                title = 'Second Degree Destruction of Government Property',
                charges = {
                    {
                        code = 'CHG-1487',
                        title = 'Second Degree Destruction of Government Property',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1493',
        title = 'Third Degree Identity Fraud',
        sections = {
            {
                section = 'Section 1493',
                title = 'Third Degree Identity Fraud',
                charges = {
                    {
                        code = 'CHG-1493',
                        title = 'Third Degree Identity Fraud',
                        fine = "5000-15000",
                        jail = "1-5",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1497',
        title = 'Third Degree Distribution of Counterfeit Currency',
        sections = {
            {
                section = 'Section 1497',
                title = 'Third Degree Distribution of Counterfeit Currency',
                charges = {
                    {
                        code = 'CHG-1497',
                        title = 'Third Degree Distribution of Counterfeit Currency',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1500',
        title = 'First Degree Blackmail',
        sections = {
            {
                section = 'Section 1500',
                title = 'First Degree Blackmail',
                charges = {
                    {
                        code = 'CHG-1500',
                        title = 'First Degree Blackmail',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1505',
        title = 'Attempted Corruption',
        sections = {
            {
                section = 'Section 1505',
                title = 'Attempted Corruption',
                charges = {
                    {
                        code = 'CHG-1505',
                        title = 'Attempted Corruption',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1506',
        title = 'Second Degree Weapons Trafficking',
        sections = {
            {
                section = 'Section 1506',
                title = 'Second Degree Weapons Trafficking',
                charges = {
                    {
                        code = 'CHG-1506',
                        title = 'Second Degree Weapons Trafficking',
                        fine = "5000-15000",
                        jail = "3-7",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1508',
        title = 'Conspiracy to Commit Armed Robbery',
        sections = {
            {
                section = 'Section 1508',
                title = 'Conspiracy to Commit Armed Robbery',
                charges = {
                    {
                        code = 'CHG-1508',
                        title = 'Conspiracy to Commit Armed Robbery',
                        fine = "5000-15000",
                        jail = "13-17",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1513',
        title = 'Aggravated Gang Activity',
        sections = {
            {
                section = 'Section 1513',
                title = 'Aggravated Gang Activity',
                charges = {
                    {
                        code = 'CHG-1513',
                        title = 'Aggravated Gang Activity',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1514',
        title = 'Aggravated Obstruction of Justice',
        sections = {
            {
                section = 'Section 1514',
                title = 'Aggravated Obstruction of Justice',
                charges = {
                    {
                        code = 'CHG-1514',
                        title = 'Aggravated Obstruction of Justice',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1520',
        title = 'Attempted Vandalism',
        sections = {
            {
                section = 'Section 1520',
                title = 'Attempted Vandalism',
                charges = {
                    {
                        code = 'CHG-1520',
                        title = 'Attempted Vandalism',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1528',
        title = 'Third Degree Grand Theft Auto',
        sections = {
            {
                section = 'Section 1528',
                title = 'Third Degree Grand Theft Auto',
                charges = {
                    {
                        code = 'CHG-1528',
                        title = 'Third Degree Grand Theft Auto',
                        fine = "5000-15000",
                        jail = "1-5",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1529',
        title = 'Second Degree Failure to Comply with Lawful Order',
        sections = {
            {
                section = 'Section 1529',
                title = 'Second Degree Failure to Comply with Lawful Order',
                charges = {
                    {
                        code = 'CHG-1529',
                        title = 'Second Degree Failure to Comply with Lawful Order',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1532',
        title = 'First Degree Burglary',
        sections = {
            {
                section = 'Section 1532',
                title = 'First Degree Burglary',
                charges = {
                    {
                        code = 'CHG-1532',
                        title = 'First Degree Burglary',
                        fine = "5000-15000",
                        jail = "6-10",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1533',
        title = 'Attempted Distribution of Counterfeit Currency',
        sections = {
            {
                section = 'Section 1533',
                title = 'Attempted Distribution of Counterfeit Currency',
                charges = {
                    {
                        code = 'CHG-1533',
                        title = 'Attempted Distribution of Counterfeit Currency',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1534',
        title = 'Conspiracy to Commit Bribery of Public Official',
        sections = {
            {
                section = 'Section 1534',
                title = 'Conspiracy to Commit Bribery of Public Official',
                charges = {
                    {
                        code = 'CHG-1534',
                        title = 'Conspiracy to Commit Bribery of Public Official',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1536',
        title = 'Second Degree Murder',
        sections = {
            {
                section = 'Section 1536',
                title = 'Second Degree Murder',
                charges = {
                    {
                        code = 'CHG-1536',
                        title = 'Second Degree Murder',
                        fine = "5000-15000",
                        jail = "23-27",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1539',
        title = 'First Degree False Imprisonment',
        sections = {
            {
                section = 'Section 1539',
                title = 'First Degree False Imprisonment',
                charges = {
                    {
                        code = 'CHG-1539',
                        title = 'First Degree False Imprisonment',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1540',
        title = 'Third Degree Manslaughter',
        sections = {
            {
                section = 'Section 1540',
                title = 'Third Degree Manslaughter',
                charges = {
                    {
                        code = 'CHG-1540',
                        title = 'Third Degree Manslaughter',
                        fine = "5000-15000",
                        jail = "4-8",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1542',
        title = 'Third Degree Sabotage of Infrastructure',
        sections = {
            {
                section = 'Section 1542',
                title = 'Third Degree Sabotage of Infrastructure',
                charges = {
                    {
                        code = 'CHG-1542',
                        title = 'Third Degree Sabotage of Infrastructure',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1545',
        title = 'First Degree Distribution of Counterfeit Currency',
        sections = {
            {
                section = 'Section 1545',
                title = 'First Degree Distribution of Counterfeit Currency',
                charges = {
                    {
                        code = 'CHG-1545',
                        title = 'First Degree Distribution of Counterfeit Currency',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1549',
        title = 'First Degree Aggravated Arson',
        sections = {
            {
                section = 'Section 1549',
                title = 'First Degree Aggravated Arson',
                charges = {
                    {
                        code = 'CHG-1549',
                        title = 'First Degree Aggravated Arson',
                        fine = "5000-15000",
                        jail = "4-8",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1550',
        title = 'Aggravated Terrorism',
        sections = {
            {
                section = 'Section 1550',
                title = 'Aggravated Terrorism',
                charges = {
                    {
                        code = 'CHG-1550',
                        title = 'Aggravated Terrorism',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1553',
        title = 'First Degree Possession of Stolen Property',
        sections = {
            {
                section = 'Section 1553',
                title = 'First Degree Possession of Stolen Property',
                charges = {
                    {
                        code = 'CHG-1553',
                        title = 'First Degree Possession of Stolen Property',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    



                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1560',
        title = 'Aggravated Resisting Arrest',
        sections = {
            {
                section = 'Section 1560',
                title = 'Aggravated Resisting Arrest',
                charges = {
                    {
                        code = 'CHG-1560',
                        title = 'Aggravated Resisting Arrest',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1562',
        title = 'Third Degree Counterfeiting Currency',
        sections = {
            {
                section = 'Section 1562',
                title = 'Third Degree Counterfeiting Currency',
                charges = {
                    {
                        code = 'CHG-1562',
                        title = 'Third Degree Counterfeiting Currency',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1567',
        title = 'First Degree Sabotage of Infrastructure',
        sections = {
            {
                section = 'Section 1567',
                title = 'First Degree Sabotage of Infrastructure',
                charges = {
                    {
                        code = 'CHG-1567',
                        title = 'First Degree Sabotage of Infrastructure',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    

                            

                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1577',
        title = 'Second Degree Witness Tampering',
        sections = {
            {
                section = 'Section 1577',
                title = 'Second Degree Witness Tampering',
                charges = {
                    {
                        code = 'CHG-1577',
                        title = 'Second Degree Witness Tampering',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1578',
        title = 'Attempted Criminal Mischief',
        sections = {
            {
                section = 'Section 1578',
                title = 'Attempted Criminal Mischief',
                charges = {
                    {
                        code = 'CHG-1578',
                        title = 'Attempted Criminal Mischief',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1580',
        title = 'Attempted Conspiracy to Commit Felony',
        sections = {
            {
                section = 'Section 1580',
                title = 'Attempted Conspiracy to Commit Felony',
                charges = {
                    {
                        code = 'CHG-1580',
                        title = 'Attempted Conspiracy to Commit Felony',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1588',
        title = 'Aggravated Distribution of Counterfeit Currency',
        sections = {
            {
                section = 'Section 1588',
                title = 'Aggravated Distribution of Counterfeit Currency',
                charges = {
                    {
                        code = 'CHG-1588',
                        title = 'Aggravated Distribution of Counterfeit Currency',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    



                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1590',
        title = 'First Degree Use of Weapon in Commission of a Felony',
        sections = {
            {
                section = 'Section 1590',
                title = 'First Degree Use of Weapon in Commission of a Felony',
                charges = {
                    {
                        code = 'CHG-1590',
                        title = 'First Degree Use of Weapon in Commission of a Felony',
                        fine = "5000-15000",
                        jail = "3-7",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1594',
        title = 'Attempted Possession of Counterfeit Currency',
        sections = {
            {
                section = 'Section 1594',
                title = 'Attempted Possession of Counterfeit Currency',
                charges = {
                    {
                        code = 'CHG-1594',
                        title = 'Attempted Possession of Counterfeit Currency',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1605',
        title = 'First Degree Perjury',
        sections = {
            {
                section = 'Section 1605',
                title = 'First Degree Perjury',
                charges = {
                    {
                        code = 'CHG-1605',
                        title = 'First Degree Perjury',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1619',
        title = 'Attempted Aggravated Arson',
        sections = {
            {
                section = 'Section 1619',
                title = 'Attempted Aggravated Arson',
                charges = {
                    {
                        code = 'CHG-1619',
                        title = 'Attempted Aggravated Arson',
                        fine = "5000-15000",
                        jail = "4-8",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1624',
        title = 'Attempted Evidence Tampering',
        sections = {
            {
                section = 'Section 1624',
                title = 'Attempted Evidence Tampering',
                charges = {
                    {
                        code = 'CHG-1624',
                        title = 'Attempted Evidence Tampering',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1626',
        title = 'Second Degree Aiding Escape',
        sections = {
            {
                section = 'Section 1626',
                title = 'Second Degree Aiding Escape',
                charges = {
                    {
                        code = 'CHG-1626',
                        title = 'Second Degree Aiding Escape',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    



                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1632',
        title = 'Attempted Racketeering',
        sections = {
            {
                section = 'Section 1632',
                title = 'Attempted Racketeering',
                charges = {
                    {
                        code = 'CHG-1632',
                        title = 'Attempted Racketeering',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1633',
        title = 'Second Degree Escape from Custody',
        sections = {
            {
                section = 'Section 1633',
                title = 'Second Degree Escape from Custody',
                charges = {
                    {
                        code = 'CHG-1633',
                        title = 'Second Degree Escape from Custody',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1637',
        title = 'First Degree Grand Theft Auto',
        sections = {
            {
                section = 'Section 1637',
                title = 'First Degree Grand Theft Auto',
                charges = {
                    {
                        code = 'CHG-1637',
                        title = 'First Degree Grand Theft Auto',
                        fine = "5000-15000",
                        jail = "1-5",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1642',
        title = 'Third Degree Drug Trafficking',
        sections = {
            {
                section = 'Section 1642',
                title = 'Third Degree Drug Trafficking',
                charges = {
                    {
                        code = 'CHG-1642',
                        title = 'Third Degree Drug Trafficking',
                        fine = "5000-15000",
                        jail = "6-10",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1647',
        title = 'Conspiracy to Commit Terroristic Threats',
        sections = {
            {
                section = 'Section 1647',
                title = 'Conspiracy to Commit Terroristic Threats',
                charges = {
                    {
                        code = 'CHG-1647',
                        title = 'Conspiracy to Commit Terroristic Threats',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1653',
        title = 'Conspiracy to Commit Evidence Tampering',
        sections = {
            {
                section = 'Section 1653',
                title = 'Conspiracy to Commit Evidence Tampering',
                charges = {
                    {
                        code = 'CHG-1653',
                        title = 'Conspiracy to Commit Evidence Tampering',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1654',
        title = 'Conspiracy to Commit Grand Theft Auto',
        sections = {
            {
                section = 'Section 1654',
                title = 'Conspiracy to Commit Grand Theft Auto',
                charges = {
                    {
                        code = 'CHG-1654',
                        title = 'Conspiracy to Commit Grand Theft Auto',
                        fine = "5000-15000",
                        jail = "1-5",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1660',
        title = 'Second Degree Manslaughter',
        sections = {
            {
                section = 'Section 1660',
                title = 'Second Degree Manslaughter',
                charges = {
                    {
                        code = 'CHG-1660',
                        title = 'Second Degree Manslaughter',
                        fine = "5000-15000",
                        jail = "4-8",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1663',
        title = 'First Degree Drug Possession',
        sections = {
            {
                section = 'Section 1663',
                title = 'First Degree Drug Possession',
                charges = {
                    {
                        code = 'CHG-1663',
                        title = 'First Degree Drug Possession',
                        fine = "5000-15000",
                        jail = "6-10",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1665',
        title = 'First Degree Racketeering',
        sections = {
            {
                section = 'Section 1665',
                title = 'First Degree Racketeering',
                charges = {
                    {
                        code = 'CHG-1665',
                        title = 'First Degree Racketeering',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1670',
        title = 'Aggravated Evidence Tampering',
        sections = {
            {
                section = 'Section 1670',
                title = 'Aggravated Evidence Tampering',
                charges = {
                    {
                        code = 'CHG-1670',
                        title = 'Aggravated Evidence Tampering',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1671',
        title = 'Attempted Manslaughter',
        sections = {
            {
                section = 'Section 1671',
                title = 'Attempted Manslaughter',
                charges = {
                    {
                        code = 'CHG-1671',
                        title = 'Attempted Manslaughter',
                        fine = "5000-15000",
                        jail = "4-8",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1677',
        title = 'Attempted Kidnapping',
        sections = {
            {
                section = 'Section 1677',
                title = 'Attempted Kidnapping',
                charges = {
                    {
                        code = 'CHG-1677',
                        title = 'Attempted Kidnapping',
                        fine = "5000-15000",
                        jail = "10-14",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1687',
        title = 'Aggravated Perjury',
        sections = {
            {
                section = 'Section 1687',
                title = 'Aggravated Perjury',
                charges = {
                    {
                        code = 'CHG-1687',
                        title = 'Aggravated Perjury',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1696',
        title = 'Third Degree Failure to Comply with Lawful Order',
        sections = {
            {
                section = 'Section 1696',
                title = 'Third Degree Failure to Comply with Lawful Order',
                charges = {
                    {
                        code = 'CHG-1696',
                        title = 'Third Degree Failure to Comply with Lawful Order',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1700',
        title = 'Second Degree Bribery of Public Official',
        sections = {
            {
                section = 'Section 1700',
                title = 'Second Degree Bribery of Public Official',
                charges = {
                    {
                        code = 'CHG-1700',
                        title = 'Second Degree Bribery of Public Official',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1709',
        title = 'Third Degree Use of Explosive Device',
        sections = {
            {
                section = 'Section 1709',
                title = 'Third Degree Use of Explosive Device',
                charges = {
                    {
                        code = 'CHG-1709',
                        title = 'Third Degree Use of Explosive Device',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1712',
        title = 'Conspiracy to Commit Drug Possession',
        sections = {
            {
                section = 'Section 1712',
                title = 'Conspiracy to Commit Drug Possession',
                charges = {
                    {
                        code = 'CHG-1712',
                        title = 'Conspiracy to Commit Drug Possession',
                        fine = "5000-15000",
                        jail = "6-10",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1713',
        title = 'First Degree Evidence Tampering',
        sections = {
            {
                section = 'Section 1713',
                title = 'First Degree Evidence Tampering',
                charges = {
                    {
                        code = 'CHG-1713',
                        title = 'First Degree Evidence Tampering',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1715',
        title = 'First Degree Reckless Endangerment',
        sections = {
            {
                section = 'Section 1715',
                title = 'First Degree Reckless Endangerment',
                charges = {
                    {
                        code = 'CHG-1715',
                        title = 'First Degree Reckless Endangerment',
                        fine = "500-1500",
                        jail = "2-6",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    



                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1732',
        title = 'Conspiracy to Commit Aircraft Hijacking',
        sections = {
            {
                section = 'Section 1732',
                title = 'Conspiracy to Commit Aircraft Hijacking',
                charges = {
                    {
                        code = 'CHG-1732',
                        title = 'Conspiracy to Commit Aircraft Hijacking',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1734',
        title = 'Aggravated Drug Possession',
        sections = {
            {
                section = 'Section 1734',
                title = 'Aggravated Drug Possession',
                charges = {
                    {
                        code = 'CHG-1734',
                        title = 'Aggravated Drug Possession',
                        fine = "5000-15000",
                        jail = "6-10",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1736',
        title = 'Conspiracy to Commit Possession of Counterfeit Currency',
        sections = {
            {
                section = 'Section 1736',
                title = 'Conspiracy to Commit Possession of Counterfeit Currency',
                charges = {
                    {
                        code = 'CHG-1736',
                        title = 'Conspiracy to Commit Possession of Counterfeit Currency',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1737',
        title = 'Second Degree Drug Trafficking',
        sections = {
            {
                section = 'Section 1737',
                title = 'Second Degree Drug Trafficking',
                charges = {
                    {
                        code = 'CHG-1737',
                        title = 'Second Degree Drug Trafficking',
                        fine = "5000-15000",
                        jail = "6-10",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1739',
        title = 'Conspiracy to Commit Use of Explosive Device',
        sections = {
            {
                section = 'Section 1739',
                title = 'Conspiracy to Commit Use of Explosive Device',
                charges = {
                    {
                        code = 'CHG-1739',
                        title = 'Conspiracy to Commit Use of Explosive Device',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1741',
        title = 'First Degree Assault',
        sections = {
            {
                section = 'Section 1741',
                title = 'First Degree Assault',
                charges = {
                    {
                        code = 'CHG-1741',
                        title = 'First Degree Assault',
                        fine = "5000-15000",
                        jail = "4-8",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1750',
        title = 'Conspiracy to Commit Bank Fraud',
        sections = {
            {
                section = 'Section 1750',
                title = 'Conspiracy to Commit Bank Fraud',
                charges = {
                    {
                        code = 'CHG-1750',
                        title = 'Conspiracy to Commit Bank Fraud',
                        fine = "5000-15000",
                        jail = "1-5",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1751',
        title = 'First Degree Reckless Driving',
        sections = {
            {
                section = 'Section 1751',
                title = 'First Degree Reckless Driving',
                charges = {
                    {
                        code = 'CHG-1751',
                        title = 'First Degree Reckless Driving',
                        fine = "500-1500",
                        jail = "2-6",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1758',
        title = 'Conspiracy to Commit Wire Fraud',
        sections = {
            {
                section = 'Section 1758',
                title = 'Conspiracy to Commit Wire Fraud',
                charges = {
                    {
                        code = 'CHG-1758',
                        title = 'Conspiracy to Commit Wire Fraud',
                        fine = "5000-15000",
                        jail = "1-5",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1761',
        title = 'Third Degree Escape from Custody',
        sections = {
            {
                section = 'Section 1761',
                title = 'Third Degree Escape from Custody',
                charges = {
                    {
                        code = 'CHG-1761',
                        title = 'Third Degree Escape from Custody',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1763',
        title = 'Attempted Illegal Importation of Weapons',
        sections = {
            {
                section = 'Section 1763',
                title = 'Attempted Illegal Importation of Weapons',
                charges = {
                    {
                        code = 'CHG-1763',
                        title = 'Attempted Illegal Importation of Weapons',
                        fine = "5000-15000",
                        jail = "3-7",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1767',
        title = 'Conspiracy to Commit Reckless Driving',
        sections = {
            {
                section = 'Section 1767',
                title = 'Conspiracy to Commit Reckless Driving',
                charges = {
                    {
                        code = 'CHG-1767',
                        title = 'Conspiracy to Commit Reckless Driving',
                        fine = "500-1500",
                        jail = "2-6",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1771',
        title = 'Aggravated Identity Fraud',
        sections = {
            {
                section = 'Section 1771',
                title = 'Aggravated Identity Fraud',
                charges = {
                    {
                        code = 'CHG-1771',
                        title = 'Aggravated Identity Fraud',
                        fine = "5000-15000",
                        jail = "1-5",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1773',
        title = 'Attempted Resisting Arrest',
        sections = {
            {
                section = 'Section 1773',
                title = 'Attempted Resisting Arrest',
                charges = {
                    {
                        code = 'CHG-1773',
                        title = 'Attempted Resisting Arrest',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1775',
        title = 'First Degree Wire Fraud',
        sections = {
            {
                section = 'Section 1775',
                title = 'First Degree Wire Fraud',
                charges = {
                    {
                        code = 'CHG-1775',
                        title = 'First Degree Wire Fraud',
                        fine = "5000-15000",
                        jail = "1-5",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1780',
        title = 'Second Degree Bombing Public Infrastructure',
        sections = {
            {
                section = 'Section 1780',
                title = 'Second Degree Bombing Public Infrastructure',
                charges = {
                    {
                        code = 'CHG-1780',
                        title = 'Second Degree Bombing Public Infrastructure',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1783',
        title = 'Aggravated Attempted Murder',
        sections = {
            {
                section = 'Section 1783',
                title = 'Aggravated Attempted Murder',
                charges = {
                    {
                        code = 'CHG-1783',
                        title = 'Aggravated Attempted Murder',
                        fine = "500-1500",
                        jail = "23-27",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1785',
        title = 'Third Degree Drug Manufacturing',
        sections = {
            {
                section = 'Section 1785',
                title = 'Third Degree Drug Manufacturing',
                charges = {
                    {
                        code = 'CHG-1785',
                        title = 'Third Degree Drug Manufacturing',
                        fine = "5000-15000",
                        jail = "6-10",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1824',
        title = 'Attempted Reckless Driving',
        sections = {
            {
                section = 'Section 1824',
                title = 'Attempted Reckless Driving',
                charges = {
                    {
                        code = 'CHG-1824',
                        title = 'Attempted Reckless Driving',
                        fine = "500-1500",
                        jail = "2-6",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1836',
        title = 'Third Degree Possession of Stolen Property',
        sections = {
            {
                section = 'Section 1836',
                title = 'Third Degree Possession of Stolen Property',
                charges = {
                    {
                        code = 'CHG-1836',
                        title = 'Third Degree Possession of Stolen Property',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1839',
        title = 'Conspiracy to Commit Obstruction of Justice',
        sections = {
            {
                section = 'Section 1839',
                title = 'Conspiracy to Commit Obstruction of Justice',
                charges = {
                    {
                        code = 'CHG-1839',
                        title = 'Conspiracy to Commit Obstruction of Justice',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1842',
        title = 'First Degree Failure to Comply with Lawful Order',
        sections = {
            {
                section = 'Section 1842',
                title = 'First Degree Failure to Comply with Lawful Order',
                charges = {
                    {
                        code = 'CHG-1842',
                        title = 'First Degree Failure to Comply with Lawful Order',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1845',
        title = 'Conspiracy to Commit Aiding Escape',
        sections = {
            {
                section = 'Section 1845',
                title = 'Conspiracy to Commit Aiding Escape',
                charges = {
                    {
                        code = 'CHG-1845',
                        title = 'Conspiracy to Commit Aiding Escape',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1848',
        title = 'Second Degree Obstruction of Justice',
        sections = {
            {
                section = 'Section 1848',
                title = 'Second Degree Obstruction of Justice',
                charges = {
                    {
                        code = 'CHG-1848',
                        title = 'Second Degree Obstruction of Justice',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1854',
        title = 'Conspiracy to Commit Escape from Custody',
        sections = {
            {
                section = 'Section 1854',
                title = 'Conspiracy to Commit Escape from Custody',
                charges = {
                    {
                        code = 'CHG-1854',
                        title = 'Conspiracy to Commit Escape from Custody',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1866',
        title = 'Aggravated Conspiracy to Commit Felony',
        sections = {
            {
                section = 'Section 1866',
                title = 'Aggravated Conspiracy to Commit Felony',
                charges = {
                    {
                        code = 'CHG-1866',
                        title = 'Aggravated Conspiracy to Commit Felony',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1881',
        title = 'Conspiracy to Commit Murder',
        sections = {
            {
                section = 'Section 1881',
                title = 'Conspiracy to Commit Murder',
                charges = {
                    {
                        code = 'CHG-1881',
                        title = 'Conspiracy to Commit Murder',
                        fine = "500-1500",
                        jail = "23-27",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{

        chapter = 'Chapter 1904',
        title = 'Second Degree Perjury',
        sections = {
            {
                section = 'Section 1904',
                title = 'Second Degree Perjury',
                charges = {
                    {
                        code = 'CHG-1904',
                        title = 'Second Degree Perjury',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1905',
        title = 'Conspiracy to Commit Vehicle Theft',
        sections = {
            {
                section = 'Section 1905',
                title = 'Conspiracy to Commit Vehicle Theft',
                charges = {
                    {
                        code = 'CHG-1905',
                        title = 'Conspiracy to Commit Vehicle Theft',
                        fine = "5000-15000",
                        jail = "1-5",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1925',
        title = 'First Degree Criminal Mischief',
        sections = {
            {
                section = 'Section 1925',
                title = 'First Degree Criminal Mischief',
                charges = {
                    {
                        code = 'CHG-1925',
                        title = 'First Degree Criminal Mischief',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1932',
        title = 'Third Degree Corruption',
        sections = {
            {
                section = 'Section 1932',
                title = 'Third Degree Corruption',
                charges = {
                    {
                        code = 'CHG-1932',
                        title = 'Third Degree Corruption',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1933',
        title = 'Second Degree Aggravated Arson',
        sections = {
            {
                section = 'Section 1933',
                title = 'Second Degree Aggravated Arson',
                charges = {
                    {
                        code = 'CHG-1933',
                        title = 'Second Degree Aggravated Arson',
                        fine = "5000-15000",
                        jail = "4-8",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1934',
        title = 'Conspiracy to Commit Bombing Public Infrastructure',
        sections = {
            {
                section = 'Section 1934',
                title = 'Conspiracy to Commit Bombing Public Infrastructure',
                charges = {
                    {
                        code = 'CHG-1934',
                        title = 'Conspiracy to Commit Bombing Public Infrastructure',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 1961',
        title = 'Aggravated Possession of Explosives',
        sections = {
            {
                section = 'Section 1961',
                title = 'Aggravated Possession of Explosives',
                charges = {
                    {
                        code = 'CHG-1961',
                        title = 'Aggravated Possession of Explosives',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 2000',
        title = 'Attempted Terroristic Threats',
        sections = {
            {
                section = 'Section 2000',
                title = 'Attempted Terroristic Threats',
                charges = {
                    {
                        code = 'CHG-2000',
                        title = 'Attempted Terroristic Threats',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 2013',
        title = 'Conspiracy to Commit Gang Activity',
        sections = {
            {
                section = 'Section 2013',
                title = 'Conspiracy to Commit Gang Activity',
                charges = {
                    {
                        code = 'CHG-2013',
                        title = 'Conspiracy to Commit Gang Activity',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 2027',
        title = 'Second Degree Vandalism',
        sections = {
            {
                section = 'Section 2027',
                title = 'Second Degree Vandalism',
                charges = {
                    {
                        code = 'CHG-2027',
                        title = 'Second Degree Vandalism',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 2064',
        title = 'Attempted Felony Evading Police',
        sections = {
            {
                section = 'Section 2064',
                title = 'Attempted Felony Evading Police',
                charges = {
                    {
                        code = 'CHG-2064',
                        title = 'Attempted Felony Evading Police',
                        fine = "500-1500",
                        jail = "3-7",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
{
        chapter = 'Chapter 2065',
        title = 'Third Degree Possession of Counterfeit Currency',
        sections = {
            {
                section = 'Section 2065',
                title = 'Third Degree Possession of Counterfeit Currency',
                charges = {
                    {
                        code = 'CHG-2065',
                        title = 'Third Degree Possession of Counterfeit Currency',
                        fine = "500-1500",
                        jail = "1-3",
                        notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                    }
                }
            }
        }
    },
}


local function _hasChapter(name)
    for _, item in ipairs(Config.CriminalCode) do
        if item.chapter == name then
            return true
        end
    end
    return false
end

local function _chapterCodeKey(name)
    return (name:gsub('Chapter%s*', ''):gsub('[^%w]', ''))
end

for _, chapterInfo in ipairs(_remainingChapters) do
    local chapterName = chapterInfo[1]
    local chapterTitle = chapterInfo[2]

    if not _hasChapter(chapterName) then
        local key = _chapterCodeKey(chapterName)

        table.insert(Config.CriminalCode, {
            chapter = chapterName,
            title = chapterTitle,
            sections = {
                {
                    section = '18 U.S.C. ' .. key,
                    title = 'Representative section mapping',
                    charges = {
                        {
                            code = '18 USC CH' .. key .. '-001',
                            title = chapterTitle .. ' - Primary Offense',
                            fine = "1000-3000",
                        jail = "0-4",
                            notes = 'Under California law, this offense is punishable by approximately a range of years in state prison depending on the severity of the act, enhancements, use of weapons, bodily injury, number of victims, and associated criminal offenses committed.'
                        }
                    }
                }
            }
        })
    end
end
