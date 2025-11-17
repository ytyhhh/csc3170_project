import React from 'react';
import { Button, Dropdown } from 'antd';
import { GlobalOutlined } from '@ant-design/icons';
import { useTranslation } from 'react-i18next';
import { useAuthStore } from '../store/authStore';

const LanguageSwitcher = () => {
  const { i18n } = useTranslation();
  const { user } = useAuthStore();

  // 只有普通访客可以切换语言
  if (!user || user.role !== 'visitor') {
    return null;
  }

  const changeLanguage = (lng) => {
    i18n.changeLanguage(lng);
  };

  const items = [
    {
      key: 'zh',
      label: '简体中文',
      onClick: () => changeLanguage('zh')
    },
    {
      key: 'en',
      label: 'English',
      onClick: () => changeLanguage('en')
    }
  ];

  const getCurrentLanguageLabel = () => {
    return i18n.language === 'en' ? 'English' : '简体中文';
  };

  return (
    <Dropdown menu={{ items, selectedKeys: [i18n.language] }} placement="bottomRight">
      <Button 
        type="text" 
        icon={<GlobalOutlined />}
        style={{ 
          color: '#5E0088', 
          marginRight: '16px',
          fontSize: '14px',
          fontWeight: '500'
        }}
      >
        {getCurrentLanguageLabel()}
      </Button>
    </Dropdown>
  );
};

export default LanguageSwitcher;

