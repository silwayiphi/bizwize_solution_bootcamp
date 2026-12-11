import React from 'react';

export type NavKey = 'overview' | 'reconciliations' | 'history';

interface SidebarProps {
  activeNav: NavKey;
  onSelectNav: (key: NavKey) => void;
}

export const Sidebar: React.FC<SidebarProps> = ({ activeNav, onSelectNav }) => {
  return (
    <aside className="sidebar">
      <div>
        <div className="brand-header">
          <div className="brand-logo" aria-hidden="true">
            <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.2">
              <path d="M7 10l5-5 5 5" />
              <path d="M17 14l-5 5-5-5" />
            </svg>
          </div>
          <div>
            <p className="brand-title">Bizwize Solutions</p>
            <p className="brand-subtitle">Finance operations</p>
          </div>
        </div>

        <p className="nav-section-label">Workspace</p>
        <ul className="nav-list">
          <li>
            <button
              type="button"
              className={`nav-item ${activeNav === 'overview' ? 'active' : ''}`}
              onClick={() => onSelectNav('overview')}
            >
              <span className="nav-icon" aria-hidden="true">
                <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2">
                  <rect x="3" y="3" width="7" height="7" rx="1" />
                  <rect x="14" y="3" width="7" height="7" rx="1" />
                  <rect x="3" y="14" width="7" height="7" rx="1" />
                  <rect x="14" y="14" width="7" height="7" rx="1" />
                </svg>
              </span>
              Overview
            </button>
          </li>

          <li>
            <button
              type="button"
              className={`nav-item ${activeNav === 'reconciliations' ? 'active' : ''}`}
              onClick={() => onSelectNav('reconciliations')}
            >
              <span className="nav-icon" aria-hidden="true">
                <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2">
                  <path d="M17 1l4 4-4 4" />
                  <path d="M3 11V9a4 4 0 0 1 4-4h14" />
                  <path d="M7 23l-4-4 4-4" />
                  <path d="M21 13v2a4 4 0 0 1-4 4H3" />
                </svg>
              </span>
              Reconciliations
            </button>
          </li>

          <li>
            <button
              type="button"
              className={`nav-item ${activeNav === 'history' ? 'active' : ''}`}
              onClick={() => onSelectNav('history')}
            >
              <span className="nav-icon" aria-hidden="true">
                <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2">
                  <circle cx="12" cy="12" r="9" />
                  <polyline points="12 7 12 12 15 15" />
                </svg>
              </span>
              Run history
            </button>
          </li>
        </ul>
      </div>

      <div className="sidebar-footer">
        <button type="button" className="nav-item">
          <span className="nav-icon" aria-hidden="true">
            <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2">
              <circle cx="12" cy="12" r="9" />
              <path d="M9.09 9a3 3 0 0 1 5.83 1c0 2-3 3-3 3" />
              <line x1="12" y1="17" x2="12.01" y2="17" />
            </svg>
          </span>
          Help center
        </button>
      </div>
    </aside>
  );
};