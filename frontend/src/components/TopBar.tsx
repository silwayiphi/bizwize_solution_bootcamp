import React from 'react';

interface TopBarProps {
  parentLabel: string;
  currentLabel: string;
}

export const TopBar: React.FC<TopBarProps> = ({ parentLabel, currentLabel }) => {
  return (
    <header className="topbar">
      <nav className="breadcrumbs" aria-label="Breadcrumb">
        <span className="breadcrumb-parent">{parentLabel}</span>
        <span className="breadcrumb-sep">&rsaquo;</span>
        <span className="breadcrumb-current">{currentLabel}</span>
      </nav>

      <div className="workspace-pill">
        <span className="workspace-dot" />
        <span>Finance workspace</span>
      </div>
    </header>
  );
};